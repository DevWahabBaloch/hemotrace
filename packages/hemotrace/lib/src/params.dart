import 'geometry.dart';

/// What to simulate. Absorption is deliberately absent: the engines simulate
/// scattering only and record the path length per region, so absorption can be
/// applied afterwards (see `analyze`) without tracing again.
sealed class SimParams {
  const SimParams({
    required this.g,
    required this.refractiveIndex,
    required this.maxPath,
    required this.maxSteps,
  });

  /// Henyey–Greenstein anisotropy.
  final double g;

  /// Tissue index relative to the outside medium.
  final double refractiveIndex;

  /// Photons travelling further than this are dropped.
  final double maxPath;
  final int maxSteps;
}

/// Infinite slab lit by a pencil beam. Used to check the engines against
/// published reference values. Exit 0 is reflection, exit 1 transmission.
class SlabParams extends SimParams {
  const SlabParams({
    required this.scattering,
    required super.g,
    required this.thickness,
    super.refractiveIndex = 1.0,
    super.maxPath = 100,
    super.maxSteps = 100000,
  });

  final double scattering;

  /// Use [double.infinity] for a semi-infinite medium.
  final double thickness;
}

/// One LED on a finger. Every photon that leaves the skin under the ring is
/// recorded with its exit angle, so photodiodes can be placed (and moved)
/// afterwards without tracing again.
class FingerParams extends SimParams {
  const FingerParams({
    required this.scattering,
    this.geometry = const FingerGeometry(),
    this.ledAngle = 0,
    this.detectorLength = 2.6,
    this.detectorOffset = 0,
    super.g = 0.9,
    super.refractiveIndex = 1.4,
    super.maxPath = 150,
    super.maxSteps = 20000,
  });

  final FingerGeometry geometry;

  /// Scattering coefficient per [Region].
  final List<double> scattering;
  final double ledAngle;

  /// Photodiode size along the finger.
  final double detectorLength;

  /// How far along the finger the photodiodes sit from the LED, mm.
  final double detectorOffset;
}
