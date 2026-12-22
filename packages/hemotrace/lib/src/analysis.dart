import 'dart:math' as math;

import 'cpu_engine.dart';

/// Intensity reaching one exit for a given set of absorption coefficients.
class Intensity {
  const Intensity(this.value, this.standardError, this.meanDepth, this.photons);

  /// Fraction of launched light that reaches the exit.
  final double value;
  final double standardError;

  /// Weighted mean of the deepest point reached, mm.
  final double meanDepth;

  /// Number of detected photon records behind the estimate.
  final int photons;
}

/// Chooses which recorded photons a sensor sees.
class ExitWindow {
  const ExitWindow._(this.centre, this.halfWidth);

  /// A photodiode [width] mm wide at [angle] on a finger of [radius] mm.
  factory ExitWindow.photodiode(
    double angle, {
    double width = 2.6,
    double radius = 9.45,
  }) => ExitWindow._(angle, width / 2 / radius);

  /// Slab results: everything that left through the lit face.
  static const reflected = ExitWindow._(0, 0.5);

  /// Slab results: everything that left through the far face.
  static const transmitted = ExitWindow._(1, 0.5);

  final double centre, halfWidth;

  bool accepts(double exit) {
    var d = exit - centre;
    if (d > math.pi) d -= 2 * math.pi;
    if (d < -math.pi) d += 2 * math.pi;
    return d.abs() <= halfWidth;
  }
}

/// Applies Beer–Lambert absorption to the recorded paths. [absorption] is one
/// coefficient per region (only the first entry matters for slabs). [scale]
/// accounts for specular loss at entry.
Intensity intensity(
  SimResult result,
  ExitWindow window,
  List<double> absorption, {
  double scale = 1,
}) {
  final r = result.records;
  var sum = 0.0, sumSq = 0.0, depth = 0.0;
  var count = 0;
  for (var i = 0; i < r.length; i += recordStride) {
    if (!window.accepts(r[i + 6])) continue;
    var tau = 0.0;
    for (var k = 0; k < absorption.length; k++) {
      tau += absorption[k] * r[i + k];
    }
    final w = scale * math.exp(-tau);
    sum += w;
    sumSq += w * w;
    depth += w * r[i + 5];
    count++;
  }
  final n = result.launched;
  final mean = sum / n;
  final variance = math.max(0, sumSq / n - mean * mean);
  return Intensity(
    mean,
    math.sqrt(variance / n),
    sum > 0 ? depth / sum : 0,
    count,
  );
}

/// The pulsatile signal at one photodiode.
class PpgSignal {
  const PpgSignal(this.diastole, this.systole);

  final Intensity diastole;
  final Intensity systole;

  /// Steady (DC) light level.
  double get dc => diastole.value;

  /// Pulsatile (AC) amplitude.
  double get ac => diastole.value - systole.value;

  /// AC / DC, the perfusion index.
  double get perfusionIndex => dc > 0 ? ac / dc : 0;
}

PpgSignal ppgSignal(
  SimResult result,
  ExitWindow window, {
  required List<double> diastole,
  required List<double> systole,
}) => PpgSignal(
  intensity(result, window, diastole),
  intensity(result, window, systole),
);
