import 'dart:io';

import 'package:hemotrace/hemotrace.dart';

/// CPU engine throughput, compiled ahead of time:
/// `dart compile exe tool/cpu_benchmark.dart -o /tmp/cpu && /tmp/cpu`
Future<void> main() async {
  final cores = Platform.numberOfProcessors;
  for (final w in Wavelength.values) {
    final params = FingerParams(scattering: scatteringFor(w), maxPath: 100);
    Future<int> rate(int n, int workers) async {
      await simulateParallel(params, n, workers: workers);
      final times = <int>[];
      for (var i = 0; i < 5; i++) {
        final watch = Stopwatch()..start();
        await simulateParallel(params, n, workers: workers);
        times.add(watch.elapsedMicroseconds);
      }
      times.sort();
      return (n / times[2] * 1e6).round();
    }

    print(
      '${w.name}: 1 isolate ${await rate(4000, 1)}/s, '
      '$cores isolates ${await rate(40000, cores)}/s',
    );
  }
}
