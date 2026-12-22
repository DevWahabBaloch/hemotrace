import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:hemotrace/hemotrace.dart';
import 'package:hemotrace_metal/hemotrace_metal.dart';

/// Where photons are traced. The app asks for work in batches.
abstract class Tracer {
  String get name;

  /// Photons to accumulate for one view.
  int get target;
  int get batch;

  Future<SimResult> trace(SimParams params, int photons, int firstSeed);

  Future<List<List<double>>> trails(SimParams params, ExitWindow window) =>
      Isolate.run(() => detectedTrails(params, window));

  void dispose() {}

  /// Metal where it exists and works, otherwise Dart isolates.
  static Tracer best() {
    if (MetalEngine.isSupported) {
      try {
        return MetalTracer(MetalEngine());
      } on StateError {
        // No usable GPU, for example in a virtual machine.
      }
    }
    return CpuTracer();
  }
}

class MetalTracer extends Tracer {
  MetalTracer(this.engine);
  final MetalEngine engine;

  @override
  String get name => engine.deviceName;
  @override
  int get target => 1200000;
  @override
  int get batch => 150000;

  @override
  Future<SimResult> trace(SimParams params, int photons, int firstSeed) =>
      engine.run(params, photons, seed: firstSeed);

  @override
  void dispose() => engine.dispose();
}

class CpuTracer extends Tracer {
  CpuTracer({this.target = 120000, this.batch = 12000});

  final int workers = math.max(1, Platform.numberOfProcessors - 2);

  @override
  String get name => 'Dart, $workers isolates';
  @override
  final int target;
  @override
  final int batch;

  @override
  Future<SimResult> trace(SimParams params, int photons, int firstSeed) =>
      simulateParallel(params, photons, seed: firstSeed, workers: workers);
}
