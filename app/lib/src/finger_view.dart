import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:hemotrace/hemotrace.dart';

import 'lab.dart';
import 'theme.dart';

/// Seconds per heartbeat in every animation.
const beat = 0.85;

/// Modelled pulse shape, 0 at diastole and 1 at the systolic peak: a main wave
/// and a smaller dicrotic wave. It is illustrative; only its amplitude comes
/// from the simulation.
double pulse(double seconds) {
  final t = (seconds / beat) % 1;
  double bump(double at, double width) =>
      math.exp(-math.pow((t - at) / width, 2).toDouble());
  return math.min(1, bump(0.22, 0.09) + 0.35 * bump(0.5, 0.11));
}

enum _Grip { led, detector, ring }

/// Cross-section of the finger with the ring around it. Drag the LED or a
/// photodiode, or drag the band to turn the whole ring.
class FingerView extends StatefulWidget {
  const FingerView({super.key, required this.lab, this.animate = true});

  final Lab lab;
  final bool animate;

  @override
  State<FingerView> createState() => _FingerViewState();
}

class _FingerViewState extends State<FingerView>
    with SingleTickerProviderStateMixin {
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker;
  _Grip? _grip;
  int _index = 0;
  double _lastAngle = 0;

  @override
  void initState() {
    super.initState();
    // Created here, not lazily, so dispose never has to create it.
    _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6);
    if (widget.animate) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  double _angle(Offset p, Size s) =>
      math.atan2(p.dx - s.width / 2, p.dy - s.height / 2) - math.pi / 2;

  void _start(Offset p, Size size) {
    final lab = widget.lab;
    final a = _angle(p, size);
    double away(double b) => math.atan2(math.sin(a - b), math.cos(a - b)).abs();
    var best = 0.2;
    _grip = _Grip.ring;
    for (var i = 0; i < lab.detectors.length; i++) {
      if (away(lab.detectors[i]) < best) {
        best = away(lab.detectors[i]);
        _grip = _Grip.detector;
        _index = i;
      }
    }
    if (away(lab.ledAngle) < best) _grip = _Grip.led;
    if (_grip == _Grip.detector) lab.select(_index);
    _lastAngle = a;
  }

  void _move(Offset p, Size size) {
    final lab = widget.lab;
    final a = _angle(p, size);
    switch (_grip) {
      case _Grip.led:
        lab.setLedAngle(a);
      case _Grip.detector:
        lab.setDetector(_index, a);
      case _Grip.ring:
        lab.rotateRing(a - _lastAngle);
      case null:
        break;
    }
    _lastAngle = a;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        return Semantics(
          label: 'Finger cross-section with the ring sensor',
          child: GestureDetector(
            onPanStart: (d) => _start(d.localPosition, size),
            onPanUpdate: (d) => _move(d.localPosition, size),
            onPanEnd: (_) {
              if (_grip != _Grip.led) widget.lab.refreshTrails();
              _grip = null;
            },
            child: CustomPaint(
              size: size,
              painter: _FingerPainter(widget.lab, _time),
            ),
          ),
        );
      },
    );
  }
}

/// The palm side of the finger (angle 0) is drawn at the bottom.
class _FingerPainter extends CustomPainter {
  _FingerPainter(this.lab, this.time)
    : super(repaint: Listenable.merge([lab, time]));

  final Lab lab;
  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    const geo = Lab.geometry;
    final centre = size.center(Offset.zero);
    final scale = size.shortestSide / 2 / (geo.radius + 2.6);
    final colour = lightColor(lab.wavelength);
    final swell = pulse(time.value);

    // Model coordinates (mm, +x towards the palm) to pixels (palm down).
    Offset at(double x, double y) => centre + Offset(y, x) * scale;
    Offset polar(double angle, double r) =>
        at(r * math.cos(angle), r * math.sin(angle));
    void disc(Offset c, double r, Color color) =>
        canvas.drawCircle(c, r * scale, Paint()..color = color);

    disc(centre, geo.radius, const Color(0xFF6B4636));
    disc(centre, geo.epidermisInner, const Color(0xFF4A2B2E));
    disc(centre, geo.dermisInner, const Color(0xFF241A20));
    final bone = geo.bone;
    disc(at(bone.x, bone.y), bone.r, const Color(0xFF3A3A41));
    disc(at(bone.x, bone.y), bone.r * 0.45, const Color(0xFF26262C));
    for (final a in geo.arteries) {
      disc(
        at(a.x, a.y),
        a.r * (1 + 0.12 * swell),
        Color.lerp(const Color(0xFF7A1F2B), const Color(0xFFC0303F), swell)!,
      );
    }

    _paintTrails(canvas, at, scale, colour);

    // Titanium band.
    canvas.drawCircle(
      centre,
      (geo.radius + 0.75) * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 * scale
        ..shader = ui.Gradient.sweep(
          centre,
          const [
            Color(0xFF9AA0AA),
            Color(0xFF3D424C),
            Color(0xFFD5D9E0),
            Color(0xFF454A54),
            Color(0xFF9AA0AA),
          ],
          const [0, 0.25, 0.5, 0.75, 1],
        ),
    );

    // [out] and [height] place the chip within the band, mm.
    void chip(
      double angle,
      double width,
      Color fill,
      String label, {
      double out = 0.45,
      double height = 0.9,
    }) {
      canvas.save();
      final p = polar(angle, geo.radius + out);
      canvas.translate(p.dx, p.dy);
      canvas.rotate(-angle);
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: width * scale,
        height: height * scale,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(0.2 * scale)),
        Paint()..color = fill,
      );
      canvas.restore();
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(color: muted, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      if (label.isEmpty) return;
      text.paint(
        canvas,
        polar(angle, geo.radius + 2.1) - text.size.center(Offset.zero),
      );
    }

    // Glow of the LED into the skin.
    final led = polar(lab.ledAngle, geo.radius);
    canvas.drawCircle(
      led,
      2.6 * scale,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(led, 2.6 * scale, [
          colour.withValues(alpha: 0.55),
          colour.withValues(alpha: 0),
        ]),
    );
    for (var i = 0; i < lab.detectors.length; i++) {
      final active = i == lab.selected;
      chip(
        lab.detectors[i],
        lab.detectorWidth,
        active ? Colors.white : const Color(0xFF596070),
        'PD${i + 1}',
      );
    }
    if (lab.isAura) {
      // Both LEDs on the outer edge of the band, where they do not hide the
      // photodiodes. They are 3.6 mm apart along the finger.
      final leds = SensorLayout.aura.leds;
      for (var i = 0; i < leds.length; i++) {
        chip(
          lab.ledAngle - leds[lab.led].angle + leds[i].angle,
          1.8,
          i == lab.led ? colour : const Color(0xFF596070),
          '',
          out: 1.2,
          height: 0.5,
        );
      }
    } else {
      chip(lab.ledAngle, 2.0, colour, 'LED');
    }
  }

  void _paintTrails(
    Canvas canvas,
    Offset Function(double, double) at,
    double scale,
    Color colour,
  ) {
    final faint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..blendMode = BlendMode.plus
      ..color = colour.withValues(alpha: 0.09);
    final spark = Paint()..blendMode = BlendMode.plus;
    for (var i = 0; i < lab.trails.length; i++) {
      final t = lab.trails[i];
      final points = [
        for (var j = 0; j + 1 < t.length; j += 2) at(t[j], t[j + 1]),
      ];
      canvas.drawPoints(ui.PointMode.polygon, points, faint);
      // A bright head running along each path, staggered between paths.
      final head = ((time.value * 0.45 + i * 0.137) % 1) * (points.length - 1);
      final k = head.floor();
      if (k + 1 >= points.length) continue;
      for (var tail = 0; tail < 5 && k - tail >= 0; tail++) {
        spark.color = colour.withValues(alpha: 0.8 - tail * 0.15);
        canvas.drawCircle(points[k - tail], 2.2 - tail * 0.3, spark);
      }
    }
  }

  @override
  bool shouldRepaint(_FingerPainter old) => old.lab != lab;
}
