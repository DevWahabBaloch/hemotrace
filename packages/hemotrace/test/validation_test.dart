import 'dart:math' as math;

import 'package:hemotrace/hemotrace.dart';
import 'package:test/test.dart';

/// Reference values: L. Wang and S. L. Jacques, MCML manual, Tables 6.1 and 6.2.
void main() {
  test('slab, matched index: van de Hulst (1980)', () async {
    // mua 10 /cm, mus 90 /cm, g 0.75, d 0.02 cm.
    const params = SlabParams(scattering: 9, g: 0.75, thickness: 0.2);
    final r = await simulateParallel(params, 400000, workers: 8);
    final rd = intensity(r, ExitWindow.reflected, const [1.0]);
    final tt = intensity(r, ExitWindow.transmitted, const [1.0]);
    expect(rd.value, closeTo(0.09739, 4 * rd.standardError));
    expect(tt.value, closeTo(0.66096, 4 * tt.standardError));
  });

  test('semi-infinite, mismatched index: Giovanelli (1955)', () async {
    // mua 10 /cm, mus 90 /cm, g 0, n 1.5. The quoted 0.2600 is the total
    // reflectance: it includes the 4 % mirror reflection at the surface.
    const params = SlabParams(
      scattering: 9,
      g: 0,
      thickness: double.infinity,
      refractiveIndex: 1.5,
    );
    final r = await simulateParallel(params, 400000, workers: 8);
    final rsp = math.pow(0.5 / 2.5, 2).toDouble();
    final rd = intensity(r, ExitWindow.reflected, const [1.0], scale: 1 - rsp);
    // The reference is quoted to four digits.
    expect(rsp + rd.value, closeTo(0.2600, 4 * rd.standardError + 0.00005));
  });

  test('result does not depend on the number of isolates', () async {
    const params = SlabParams(scattering: 9, g: 0.75, thickness: 0.2);
    final a = await simulateParallel(params, 20000, workers: 1);
    final b = await simulateParallel(params, 20000, workers: 7);
    expect(
      intensity(b, ExitWindow.reflected, const [1.0]).value,
      closeTo(intensity(a, ExitWindow.reflected, const [1.0]).value, 1e-12),
    );
  });

  group('finger model', () {
    const angles = [0.35, 0.9];
    late SimResult result;
    final params = FingerParams(
      scattering: scatteringFor(Wavelength.green),
      maxPath: 60,
    );

    setUpAll(() async {
      result = await simulateParallel(params, 60000, workers: 8);
    });

    PpgSignal at(int detector, {double melanin = 0.05}) {
      final p = Physiology(melanin: melanin);
      return ppgSignal(
        result,
        ExitWindow.photodiode(angles[detector]),
        diastole: absorptionFor(Wavelength.green, p, systole: false),
        systole: absorptionFor(Wavelength.green, p, systole: true),
      );
    }

    test('the far photodiode gets less light but looks deeper', () {
      expect(at(1).dc, lessThan(at(0).dc));
      expect(at(1).diastole.meanDepth, greaterThan(at(0).diastole.meanDepth));
    });

    test('a pulse lowers the detected light', () {
      expect(at(0).ac, greaterThan(0));
    });

    test('more melanin means less light', () {
      expect(at(0, melanin: 0.3).dc, lessThan(at(0, melanin: 0.03).dc));
    });

    test('bone, epidermis and arteries are where the model says', () {
      const geo = FingerGeometry();
      expect(geo.regionAt(9.4, 0), Region.epidermis);
      expect(geo.regionAt(8.5, 0), Region.dermis);
      expect(geo.regionAt(-1.2, 0), Region.bone);
      expect(geo.regionAt(geo.arteries[0].x, geo.arteries[0].y), Region.artery);
    });

    test('the sweep agrees with a single photodiode window', () {
      const body = Physiology();
      final dia = absorptionFor(Wavelength.green, body, systole: false);
      final sys = absorptionFor(Wavelength.green, body, systole: true);
      // One bin per window makes the two computations identical.
      final s = sweep(result, diastole: dia, systole: sys, bins: 20, width: 2);
      final half = 3.14159265358979 / 20;
      final window = ExitWindow.photodiode(
        s.angles[11],
        width: 2 * half * 9.45,
      );
      expect(s.dc[11], closeTo(intensity(result, window, dia).value, 1e-9));
    });

    test('trails end on the skin inside the photodiode window', () {
      final window = ExitWindow.photodiode(0.35);
      final trails = detectedTrails(params, window, count: 3);
      expect(trails, hasLength(3));
      for (final t in trails) {
        final x = t[t.length - 2], y = t.last;
        expect(math.sqrt(x * x + y * y), closeTo(9.45, 0.01));
        expect(window.accepts(math.atan2(y, x)), isTrue);
      }
    });
  });
}
