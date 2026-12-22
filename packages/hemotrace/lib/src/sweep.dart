import 'dart:math' as math;

import 'cpu_engine.dart';

/// Signal at every photodiode position around the finger.
class Sweep {
  const Sweep(this.angles, this.dc, this.ac, this.photons);

  /// Window centres, radians in (-π, π].
  final List<double> angles;
  final List<double> dc, ac;

  /// Recorded photons behind each position; small numbers mean noisy values.
  final List<int> photons;

  /// Pulsatile amplitude over shot noise, AC/√DC, in arbitrary units.
  double quality(int i) => dc[i] > 0 ? ac[i] / math.sqrt(dc[i]) : 0;

  double perfusionIndex(int i) => dc[i] > 0 ? ac[i] / dc[i] : 0;
}

/// Evaluates a photodiode [width] mm wide at [bins] positions in one pass over
/// the records.
Sweep sweep(
  SimResult result, {
  required List<double> diastole,
  required List<double> systole,
  double width = 2.6,
  double radius = 9.45,
  int bins = 144,
}) {
  final dia = List<double>.filled(bins, 0);
  final sys = List<double>.filled(bins, 0);
  final count = List<int>.filled(bins, 0);
  final step = 2 * math.pi / bins;
  final r = result.records;
  for (var i = 0; i < r.length; i += recordStride) {
    var a = 0.0, b = 0.0;
    for (var k = 0; k < diastole.length; k++) {
      a += diastole[k] * r[i + k];
      b += systole[k] * r[i + k];
    }
    final bin = ((r[i + 6] + math.pi) / step).floor() % bins;
    count[bin]++;
    dia[bin] += math.exp(-a);
    sys[bin] += math.exp(-b);
  }

  // Slide a window one photodiode wide over the fine bins.
  final half = math.max(0, ((width / radius / step - 1) / 2).round());
  final angles = <double>[], dc = <double>[], ac = <double>[];
  final photons = <int>[];
  for (var i = 0; i < bins; i++) {
    var a = 0.0, b = 0.0;
    var n = 0;
    for (var j = -half; j <= half; j++) {
      n += count[(i + j) % bins];
      a += dia[(i + j) % bins];
      b += sys[(i + j) % bins];
    }
    angles.add(-math.pi + (i + 0.5) * step);
    dc.add(a / result.launched);
    ac.add((a - b) / result.launched);
    photons.add(n);
  }
  return Sweep(angles, dc, ac, photons);
}
