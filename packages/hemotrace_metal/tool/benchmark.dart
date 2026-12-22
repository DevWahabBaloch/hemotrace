import 'dart:io';

import 'package:hemotrace/hemotrace.dart';
import 'package:hemotrace_metal/hemotrace_metal.dart';

/// Photons per second, Dart isolates against Metal. Each number is the median
/// of five timed runs after one warm-up.
Future<void> main() async {
  final gpu = MetalEngine();
  final cores = Platform.numberOfProcessors;
  print('GPU: ${gpu.deviceName}, CPU cores: $cores');

  Future<double> rate(int n, Future<SimResult> Function(int) run) async {
    await run(n);
    final times = <int>[];
    for (var i = 0; i < 5; i++) {
      final watch = Stopwatch()..start();
      await run(n);
      times.add(watch.elapsedMicroseconds);
    }
    times.sort();
    return n / times[2] * 1e6;
  }

  for (final w in Wavelength.values) {
    final params = FingerParams(scattering: scatteringFor(w), maxPath: 100);
    final one = await rate(4000, (n) async => simulate(params, n));
    final many = await rate(
      40000,
      (n) => simulateParallel(params, n, workers: cores),
    );
    final metal = await rate(400000, (n) => gpu.run(params, n));
    print(
      '${w.name}: 1 isolate ${one.round()}/s, $cores isolates '
      '${many.round()}/s, Metal ${metal.round()}/s '
      '(${(metal / many).toStringAsFixed(1)}x all cores)',
    );
  }
  gpu.dispose();
}
