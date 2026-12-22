import 'package:hemotrace/hemotrace.dart';
import 'package:hemotrace_metal/hemotrace_metal.dart';

/// Prints what the finger model predicts, to compare with published trends.
Future<void> main() async {
  final gpu = MetalEngine();
  const body = Physiology();
  final runs = {
    for (final w in Wavelength.values)
      w: await gpu.run(FingerParams(scattering: scatteringFor(w)), 1500000),
  };
  PpgSignal at(Wavelength w, double angle, Physiology p) => ppgSignal(
    runs[w]!,
    ExitWindow.photodiode(angle),
    diastole: absorptionFor(w, p, systole: false),
    systole: absorptionFor(w, p, systole: true),
  );
  for (final w in Wavelength.values) {
    print('${w.name}: recorded ${runs[w]!.detected}');
    for (final a in [0.3, 0.5, 0.8, 1.2, 1.8, 2.6]) {
      final s = at(w, a, body);
      final dark = at(w, a, const Physiology(melanin: 0.3));
      print(
        '  angle $a  dc ${s.dc.toStringAsExponential(2)}  '
        'PI ${(100 * s.perfusionIndex).toStringAsFixed(2)}%  '
        'depth ${s.diastole.meanDepth.toStringAsFixed(2)}mm  '
        'n ${s.diastole.photons}  dark/light dc '
        '${(dark.dc / s.dc).toStringAsFixed(2)}',
      );
    }
  }
  print('R = PI_red / PI_ir at 0.5 rad');
  for (final spo2 in [1.0, 0.95, 0.9, 0.8, 0.7]) {
    final p = Physiology(spo2: spo2);
    final dark = Physiology(spo2: spo2, melanin: 0.3);
    double r(Physiology p) =>
        at(Wavelength.red, 0.5, p).perfusionIndex /
        at(Wavelength.infrared, 0.5, p).perfusionIndex;
    print(
      '  SpO2 $spo2: R ${r(p).toStringAsFixed(3)}  '
      'dark ${r(dark).toStringAsFixed(3)}',
    );
  }
  gpu.dispose();
}
