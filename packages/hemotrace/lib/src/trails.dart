import 'analysis.dart';
import 'cpu_engine.dart';
import 'params.dart';

/// Paths of photons that reach [window], for drawing. Each path is a flat list
/// of x, y pairs in the finger cross-section, thinned to [maxVertices].
List<List<double>> detectedTrails(
  SimParams params,
  ExitWindow window, {
  int count = 60,
  int maxPhotons = 30000,
  int maxVertices = 160,
  int seed = 99,
}) {
  final found = <List<double>>[];
  for (var i = 0; i < maxPhotons && found.length < count; i++) {
    final trail = <List<double>>[];
    final r = simulate(params, 1, seed: seed, firstPhoton: i, trail: trail);
    if (r.detected == 0 || !window.accepts(r.records[6])) continue;
    final v = trail.first;
    final vertices = v.length ~/ 3;
    final stride = (vertices / maxVertices).ceil().clamp(1, vertices);
    found.add([
      for (var j = 0; j < vertices; j += stride) ...[v[3 * j], v[3 * j + 1]],
      v[v.length - 3],
      v[v.length - 2],
    ]);
  }
  return found;
}
