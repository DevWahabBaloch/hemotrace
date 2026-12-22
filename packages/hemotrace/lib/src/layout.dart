import 'kicad.dart';

/// An LED or photodiode on the inside of the ring.
class Optic {
  const Optic(this.name, this.angle, this.axial);

  final String name;

  /// Around the finger, radians, relative to the flex anchor.
  final double angle;

  /// Along the finger, mm.
  final double axial;
}

class SensorLayout {
  const SensorLayout({required this.leds, required this.photodiodes});

  final List<Optic> leds, photodiodes;

  /// HeyPCB's Aura Ring, revision B.4, from `heypcb-ring-2.kicad_pcb`
  /// (MIT, © 2026 HeyPCB, https://heypcb.ai/ring) with [auraWrap] applied.
  /// The ring has not been built or tested.
  static const aura = SensorLayout(
    leds: [Optic('D2', -0.128889, 0), Optic('D1', 0.128889, 0)],
    photodiodes: [
      Optic('PD1', -0.257778, 3.6),
      Optic('PD2', 0, 3.6),
      Optic('PD3', 0.257778, 3.6),
    ],
  );

  /// SFH 2704A package body around and along the finger, mm. The light
  /// sensitive area is smaller, so absolute light levels are optimistic.
  static const auraPhotodiodeWidth = 1.8;
  static const auraPhotodiodeLength = 2.0;
}

/// How a flat flex board is bent into the ring. Holds only for parts on the
/// round section of the flex.
class FlexWrap {
  const FlexWrap({required this.anchorX, required this.radius});

  /// Board x that ends up at angle 0.
  final double anchorX;

  /// Radius of the flex's neutral axis, mm.
  final double radius;
}

/// From `cad/ring_layout.py` in the Aura release: R = 11.25, and the anchor at
/// x = −4.9 on a board centred on x = 15.
const auraWrap = FlexWrap(anchorX: 10.1, radius: 11.25);

/// Places the footprints whose reference starts with [led] or [photodiode].
/// Axial positions are measured from the first LED.
SensorLayout layoutFromBoard(
  List<Footprint> footprints,
  FlexWrap wrap, {
  String led = 'D',
  String photodiode = 'PD',
}) {
  List<Footprint> named(String prefix) {
    final pattern = RegExp('^${RegExp.escape(prefix)}[0-9]+\$');
    return [
      for (final f in footprints)
        if (pattern.hasMatch(f.reference)) f,
    ]..sort((a, b) => a.x.compareTo(b.x));
  }

  final leds = named(led), pds = named(photodiode);
  if (leds.isEmpty || pds.isEmpty) {
    throw FormatException('No "$led" or "$photodiode" footprints found');
  }
  final row = leds.first.y;
  Optic place(Footprint f) => Optic(
    f.reference,
    (f.x - wrap.anchorX) / wrap.radius,
    // KiCad y points down.
    row - f.y,
  );
  return SensorLayout(
    leds: [for (final f in leds) place(f)],
    photodiodes: [for (final f in pds) place(f)],
  );
}
