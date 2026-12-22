/// Metal compute backend for package:hemotrace.
library;

import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:hemotrace/hemotrace.dart';

import 'src/kernel.dart';

@Native<Pointer<Void> Function(Pointer<Utf8>, Pointer<Utf8>, Int32)>(
  symbol: 'ht_create',
)
external Pointer<Void> _create(
  Pointer<Utf8> source,
  Pointer<Utf8> err,
  int len,
);

@Native<Pointer<Utf8> Function(Pointer<Void>)>(symbol: 'ht_device_name')
external Pointer<Utf8> _deviceName(Pointer<Void> context);

@Native<Void Function(Pointer<Void>)>(symbol: 'ht_destroy')
external void _destroy(Pointer<Void> context);

@Native<
  Int32 Function(
    Pointer<Void>,
    Pointer<Uint32>,
    Int32,
    Uint32,
    Pointer<Float>,
    Pointer<Uint32>,
  )
>(symbol: 'ht_run')
external int _run(
  Pointer<Void> context,
  Pointer<Uint32> params,
  int words,
  int photons,
  Pointer<Float> out,
  Pointer<Uint32> count,
);

/// Traces photons on the GPU. One instance compiles the kernel once; call
/// [dispose] after the last [run] has completed.
class MetalEngine {
  MetalEngine._(this._context);

  /// Metal exists on iOS and macOS only.
  static bool get isSupported => Platform.isIOS || Platform.isMacOS;

  /// Throws [StateError] if there is no Metal device or compilation fails.
  factory MetalEngine() {
    if (!isSupported) throw StateError('Metal needs iOS or macOS');
    final source = kernelSource.toNativeUtf8();
    final error = calloc<Uint8>(2048).cast<Utf8>();
    try {
      final context = _create(source, error, 2048);
      if (context == nullptr) throw StateError(error.toDartString());
      return MetalEngine._(context);
    } finally {
      calloc.free(source);
      calloc.free(error);
    }
  }

  Pointer<Void> _context;

  String get deviceName => _deviceName(_context).toDartString();

  /// Runs on a helper isolate so the UI thread never waits for the GPU.
  Future<SimResult> run(SimParams params, int photons, {int seed = 1}) {
    if (_context == nullptr) throw StateError('MetalEngine was disposed');
    final address = _context.address;
    final words = packParams(params, seed);
    return Isolate.run(() => _trace(address, words, photons));
  }

  void dispose() {
    _destroy(_context);
    _context = nullptr;
  }
}

SimResult _trace(int address, Uint32List words, int photons) {
  final params = calloc<Uint32>(words.length);
  final out = calloc<Float>(math.max(1, photons * recordStride));
  final count = calloc<Uint32>();
  try {
    params.asTypedList(words.length).setAll(0, words);
    final status = _run(
      Pointer.fromAddress(address),
      params,
      words.length,
      photons,
      out,
      count,
    );
    if (status != 0) throw StateError('Metal run failed (code $status)');
    final records = Float32List.fromList(
      out.asTypedList(count.value * recordStride),
    );
    return SimResult(photons, records);
  } finally {
    calloc.free(params);
    calloc.free(out);
    calloc.free(count);
  }
}

/// Lays out the kernel's `Params` struct as 32-bit words.
Uint32List packParams(SimParams params, int seed) {
  final data = ByteData(64 * 4);
  var at = 0;
  void u(int v) => data.setUint32(4 * at++, v, Endian.host);
  void f(double v) => data.setFloat32(4 * at++, v, Endian.host);

  final finger = params is FingerParams ? params : null;
  final slab = params is SlabParams ? params : null;
  final geo = finger?.geometry ?? const FingerGeometry();
  final arteries = geo.arteries;

  u(finger != null ? 0 : 1);
  u(seed);
  u(0); // first photon, advanced by the host per batch
  u(params.maxSteps);
  f(params.refractiveIndex);
  f(params.maxPath);
  f(params.g);
  for (var i = 0; i < regionCount; i++) {
    f(finger?.scattering[i] ?? slab!.scattering);
  }
  f(geo.radius);
  f(geo.epidermisInner);
  f(geo.dermisInner);
  f(geo.boneOffset);
  f(geo.boneRadius);
  for (final a in arteries) {
    f(a.x);
    f(a.y);
  }
  f(geo.arteryRadius);
  f(slab == null || !slab.thickness.isFinite ? -1 : slab.thickness);
  f(finger?.ledAngle ?? 0);
  f((finger?.detectorLength ?? 0) / 2);
  f(finger?.detectorOffset ?? 0);
  return Uint32List.fromList(data.buffer.asUint32List(0, at));
}
