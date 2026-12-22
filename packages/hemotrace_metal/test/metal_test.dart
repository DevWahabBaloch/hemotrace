@TestOn('mac-os')
library;

import 'dart:math' as math;

import 'package:hemotrace/hemotrace.dart';
import 'package:hemotrace_metal/hemotrace_metal.dart';
import 'package:test/test.dart';

void main() {
  late MetalEngine gpu;
  setUpAll(() => gpu = MetalEngine());
  tearDownAll(() => gpu.dispose());

  test('GPU slab matches van de Hulst', () async {
    const params = SlabParams(scattering: 9, g: 0.75, thickness: 0.2);
    final r = await gpu.run(params, 2000000);
    final rd = intensity(r, ExitWindow.reflected, const [1.0]);
    final tt = intensity(r, ExitWindow.transmitted, const [1.0]);
    expect(rd.value, closeTo(0.09739, 4 * rd.standardError));
    expect(tt.value, closeTo(0.66096, 4 * tt.standardError));
  });

  test('GPU semi-infinite mismatched matches Giovanelli', () async {
    const params = SlabParams(
      scattering: 9,
      g: 0,
      thickness: double.infinity,
      refractiveIndex: 1.5,
    );
    final r = await gpu.run(params, 1000000);
    final rd = intensity(r, ExitWindow.reflected, const [1.0], scale: 0.96);
    expect(0.04 + rd.value, closeTo(0.2600, 4 * rd.standardError + 0.00005));
  });

  for (final w in Wavelength.values) {
    test('GPU agrees with the Dart engine on the finger, ${w.name}', () async {
      final params = FingerParams(scattering: scatteringFor(w), maxPath: 60);
      final cpu = await simulateParallel(params, 120000, workers: 10, seed: 7);
      final fast = await gpu.run(params, 600000, seed: 11);
      const body = Physiology();
      final absorption = absorptionFor(w, body, systole: false);
      for (final d in const [0.35, 0.9, -0.7]) {
        final window = ExitWindow.photodiode(d);
        final a = intensity(cpu, window, absorption);
        final b = intensity(fast, window, absorption);
        final sigma = math.sqrt(
          a.standardError * a.standardError + b.standardError * b.standardError,
        );
        expect(a.photons, greaterThan(50), reason: 'detector $d too weak');
        expect(
          (a.value - b.value).abs(),
          lessThan(4 * sigma),
          reason: 'detector $d: ${a.value} vs ${b.value}, sigma $sigma',
        );
      }
    });
  }

  test('GPU agrees with Dart for photodiodes set along the finger', () async {
    final params = FingerParams(
      scattering: scatteringFor(Wavelength.infrared),
      ledAngle: SensorLayout.aura.leds.last.angle,
      detectorOffset: 3.6,
      detectorLength: SensorLayout.auraPhotodiodeLength,
      maxPath: 60,
    );
    final cpu = await simulateParallel(params, 200000, workers: 10, seed: 7);
    final fast = await gpu.run(params, 800000, seed: 11);
    final absorption = absorptionFor(
      Wavelength.infrared,
      const Physiology(),
      systole: false,
    );
    for (final pd in SensorLayout.aura.photodiodes) {
      final window = ExitWindow.photodiode(
        pd.angle,
        width: SensorLayout.auraPhotodiodeWidth,
      );
      final a = intensity(cpu, window, absorption);
      final b = intensity(fast, window, absorption);
      final sigma = math.sqrt(
        a.standardError * a.standardError + b.standardError * b.standardError,
      );
      expect(a.photons, greaterThan(100), reason: pd.name);
      expect((a.value - b.value).abs(), lessThan(4 * sigma), reason: pd.name);
    }
  });

  test('batches do not change the result', () async {
    const params = SlabParams(scattering: 9, g: 0.75, thickness: 0.2);
    // Spans several command buffers; a second run must be identical.
    final a = await gpu.run(params, 100000);
    final b = await gpu.run(params, 100000);
    expect(a.detected, b.detected);
    expect(
      intensity(a, ExitWindow.reflected, const [1.0]).value,
      closeTo(intensity(b, ExitWindow.reflected, const [1.0]).value, 1e-12),
    );
  });
}
