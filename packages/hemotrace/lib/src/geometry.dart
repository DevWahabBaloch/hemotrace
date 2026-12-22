import 'dart:math' as math;

/// Tissue regions of the finger model. The index is used in path-length records
/// and in the Metal kernel, so the order matters.
enum Region { epidermis, dermis, subcutis, bone, artery }

const int regionCount = 5;

class Circle {
  const Circle(this.x, this.y, this.r);
  final double x, y, r;

  bool contains(double px, double py) =>
      (px - x) * (px - x) + (py - y) * (py - y) < r * r;
}

/// Cross-section of a finger at the ring: concentric skin layers, a bone and two
/// digital arteries, all treated as cylinders that run along the finger (z).
///
/// Angle 0 is the palm side (+x).
class FingerGeometry {
  const FingerGeometry({
    this.radius = 9.45,
    this.epidermis = 0.1,
    this.dermis = 1.4,
    this.boneRadius = 3.5,
    this.boneOffset = -1.2,
    this.arteryRadius = 0.8,
    this.arteryDepth = 2.8,
    this.arteryAngle = 0.75,
  });

  final double radius;
  final double epidermis;
  final double dermis;
  final double boneRadius;

  /// Bone centre along x; negative is towards the back of the finger.
  final double boneOffset;

  /// Radius of the pulsating peri-arterial zone.
  final double arteryRadius;
  final double arteryDepth;

  /// Angular distance of each artery from the palm midline, radians.
  final double arteryAngle;

  double get epidermisInner => radius - epidermis;
  double get dermisInner => radius - epidermis - dermis;
  Circle get bone => Circle(boneOffset, 0, boneRadius);

  List<Circle> get arteries {
    final d = radius - arteryDepth;
    return [
      for (final a in [arteryAngle, -arteryAngle])
        Circle(d * math.cos(a), d * math.sin(a), arteryRadius),
    ];
  }

  Region regionAt(double x, double y) {
    for (final a in arteries) {
      if (a.contains(x, y)) return Region.artery;
    }
    if (bone.contains(x, y)) return Region.bone;
    final r = math.sqrt(x * x + y * y);
    if (r >= epidermisInner) return Region.epidermis;
    if (r >= dermisInner) return Region.dermis;
    return Region.subcutis;
  }
}
