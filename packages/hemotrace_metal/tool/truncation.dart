import 'package:hemotrace/hemotrace.dart';
import 'package:hemotrace_metal/hemotrace_metal.dart';

/// How much light the app's 200 mm path cutoff (the app's) loses against 300 mm.
Future<void> main() async {
  final gpu = MetalEngine();
  for (final w in Wavelength.values) {
    final runs = [
      for (final cut in [200.0, 300.0])
        await gpu.run(
          FingerParams(
            scattering: scatteringFor(w),
            maxPath: cut,
            maxSteps: 100000,
          ),
          1500000,
        ),
    ];
    final a = absorptionFor(w, const Physiology(), systole: false);
    final s = absorptionFor(w, const Physiology(), systole: true);
    final line = StringBuffer(w.name);
    for (final angle in [0.42, 1.2, 2.6]) {
      final window = ExitWindow.photodiode(angle);
      final x = ppgSignal(runs[0], window, diastole: a, systole: s);
      final y = ppgSignal(runs[1], window, diastole: a, systole: s);
      line.write(
        '  | $angle rad: dc -'
        '${(100 * (1 - x.dc / y.dc)).toStringAsFixed(1)}% '
        'PI ${(100 * x.perfusionIndex).toStringAsFixed(2)} vs '
        '${(100 * y.perfusionIndex).toStringAsFixed(2)}',
      );
    }
    print(line);
  }
  gpu.dispose();
}
