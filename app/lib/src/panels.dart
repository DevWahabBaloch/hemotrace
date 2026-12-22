import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:hemotrace/hemotrace.dart';

import 'finger_view.dart';
import 'lab.dart';
import 'theme.dart';

class Panel extends StatelessWidget {
  const Panel({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: muted,
            fontSize: 11,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

String formatSignal(double v) {
  if (v <= 0) return '—';
  if (v >= 1e-3) return '${(v * 100).toStringAsFixed(2)} %';
  return v.toStringAsExponential(1);
}

class Readouts extends StatelessWidget {
  const Readouts(this.lab, {super.key});
  final Lab lab;

  @override
  Widget build(BuildContext context) {
    final s = lab.signal;
    final enough = s != null && s.diastole.photons >= 100;
    Widget cell(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 19)),
          Text(label, style: const TextStyle(color: muted, fontSize: 11)),
        ],
      ),
    );
    return Panel(
      title: 'PD${lab.selected + 1} reading',
      child: Column(
        children: [
          Row(
            children: [
              cell('light reaching it', enough ? formatSignal(s.dc) : '—'),
              cell(
                'pulse / steady (PI)',
                enough
                    ? '${(100 * s.perfusionIndex).toStringAsFixed(2)} %'
                    : '—',
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              cell(
                'mean depth reached',
                enough ? '${s.diastole.meanDepth.toStringAsFixed(1)} mm' : '—',
              ),
              cell(
                'red / infrared ratio R',
                lab.ratio?.toStringAsFixed(2) ?? '—',
              ),
            ],
          ),
          if (s != null && !enough)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Too few photons arrive here for a reliable number.',
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

/// A scrolling trace whose amplitude is the simulated perfusion index.
class Waveform extends StatefulWidget {
  const Waveform(this.lab, {super.key, this.animate = true});
  final Lab lab;
  final bool animate;

  @override
  State<Waveform> createState() => _WaveformState();
}

class _WaveformState extends State<Waveform>
    with SingleTickerProviderStateMixin {
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker;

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

  @override
  Widget build(BuildContext context) => Panel(
    title: 'Pulse waveform (modelled shape)',
    child: SizedBox(
      height: 70,
      child: CustomPaint(painter: _WavePainter(widget.lab, _time)),
    ),
  );
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.lab, this.time)
    : super(repaint: Listenable.merge([lab, time]));
  final Lab lab;
  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final s = lab.signal;
    if (s == null || s.diastole.photons < 100) return;
    // Full height is a perfusion index of 10 %, on a square-root scale so
    // that weak infrared pulses stay visible.
    final amplitude =
        math.sqrt((s.perfusionIndex / 0.1).clamp(0, 1)) * size.height * 0.9;
    final path = Path();
    for (var x = 0.0; x <= size.width; x += 2) {
      final t = time.value - (size.width - x) / size.width * 3.4;
      final y = size.height * 0.95 - amplitude * pulse(t);
      x == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = lightColor(lab.wavelength),
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.lab != lab;
}

/// Signal and perfusion index at every photodiode position. Tap or drag to
/// move the selected photodiode there.
class PlacementChart extends StatelessWidget {
  const PlacementChart(this.lab, {super.key});
  final Lab lab;

  @override
  Widget build(BuildContext context) => Panel(
    title: 'Where should PD${lab.selected + 1} go?',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            void place(Offset p) => lab.setDetector(
              lab.selected,
              p.dx / box.maxWidth * 2 * math.pi - math.pi,
            );
            return GestureDetector(
              onTapUp: (d) {
                place(d.localPosition);
                lab.refreshTrails();
              },
              onHorizontalDragUpdate: (d) => place(d.localPosition),
              onHorizontalDragEnd: (_) => lab.refreshTrails(),
              child: SizedBox(
                height: 110,
                child: CustomPaint(painter: _SweepPainter(lab)),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '━ signal over shot noise (log)  ',
                style: TextStyle(color: lightColor(lab.wavelength)),
              ),
              const TextSpan(
                text: '━ perfusion index\n',
                style: TextStyle(color: Colors.white),
              ),
              const TextSpan(
                text:
                    'Closer to the LED gives more signal; farther gives a '
                    'larger pulse ratio. The shaded band is under the LED. '
                    'Ambient light and electronics are not modelled.',
              ),
            ],
          ),
          style: const TextStyle(color: muted, fontSize: 11),
        ),
      ],
    ),
  );
}

class _SweepPainter extends CustomPainter {
  _SweepPainter(this.lab) : super(repaint: lab);
  final Lab lab;

  @override
  void paint(Canvas canvas, Size size) {
    final c = lab.curve;
    if (c == null) return;
    double x(double angle) => (angle + math.pi) / (2 * math.pi) * size.width;
    double fromLed(double a) => math
        .atan2(math.sin(a - lab.ledAngle), math.cos(a - lab.ledAngle))
        .abs();

    // Positions with too few photons, or under the LED, are left out.
    final usable = [
      for (var i = 0; i < c.angles.length; i++)
        c.photons[i] >= 200 && fromLed(c.angles[i]) >= Lab.minSeparation,
    ];
    var peakQuality = 0.0, peakIndex = 0.0;
    for (var i = 0; i < c.angles.length; i++) {
      if (!usable[i]) continue;
      peakQuality = math.max(peakQuality, c.quality(i));
      peakIndex = math.max(peakIndex, c.perfusionIndex(i));
    }

    for (var dx = 0.0; dx < size.width; dx += 2) {
      if (fromLed(dx / size.width * 2 * math.pi - math.pi) <
          Lab.minSeparation) {
        canvas.drawRect(
          Rect.fromLTWH(dx, 0, 2, size.height),
          Paint()..color = lightColor(lab.wavelength).withValues(alpha: 0.15),
        );
      }
    }

    void curve(double Function(int) value, Color color) {
      final path = Path();
      var drawing = false;
      for (var i = 0; i < c.angles.length; i++) {
        if (!usable[i]) {
          drawing = false;
          continue;
        }
        final p = Offset(
          x(c.angles[i]),
          size.height * (1 - value(i).clamp(0, 1)),
        );
        drawing ? path.lineTo(p.dx, p.dy) : path.moveTo(p.dx, p.dy);
        drawing = true;
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color,
      );
    }

    if (peakQuality > 0) {
      // Four decades below the peak.
      curve(
        (i) => (math.log(c.quality(i) / peakQuality) / math.ln10 + 4) / 4,
        lightColor(lab.wavelength),
      );
    }
    if (peakIndex > 0) {
      curve((i) => c.perfusionIndex(i) / peakIndex, Colors.white);
    }
    final at = x(lab.detectors[lab.selected]);
    canvas.drawLine(
      Offset(at, 0),
      Offset(at, size.height),
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_SweepPainter old) => old.lab != lab;
}

class Controls extends StatelessWidget {
  const Controls(this.lab, {super.key});
  final Lab lab;

  @override
  Widget build(BuildContext context) {
    Widget slider(
      String label,
      double value,
      double min,
      double max,
      ValueChanged<double> onChanged,
    ) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13)),
        Slider(
          value: value,
          min: min,
          max: max,
          label: label,
          onChanged: onChanged,
        ),
      ],
    );
    return Panel(
      title: 'Light and body',
      child: Column(
        children: [
          SegmentedButton<Wavelength>(
            showSelectedIcon: false,
            segments: [
              for (final w in Wavelength.values)
                ButtonSegment(value: w, label: Text('${w.nm} nm')),
            ],
            selected: {lab.wavelength},
            onSelectionChanged: (s) => lab.setWavelength(s.first),
          ),
          const SizedBox(height: 12),
          SegmentedButton<Design>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: Design.free, label: Text('My design')),
              ButtonSegment(value: Design.aura, label: Text('Aura Ring')),
            ],
            selected: {lab.design},
            onSelectionChanged: (s) => lab.setDesign(s.first),
          ),
          if (lab.isAura) ...[
            const SizedBox(height: 8),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (final (i, led) in SensorLayout.aura.leds.indexed)
                  ButtonSegment(value: i, label: Text('LED ${led.name}')),
              ],
              selected: {lab.led},
              onSelectionChanged: (s) => lab.setLed(s.first),
            ),
          ],
          const SizedBox(height: 8),
          slider(
            'Skin melanin ${(lab.melanin * 100).round()} %',
            lab.melanin,
            0.01,
            0.4,
            lab.setMelanin,
          ),
          slider(
            'Blood oxygen ${(lab.spo2 * 100).round()} %',
            lab.spo2,
            0.7,
            1,
            lab.setSpo2,
          ),
        ],
      ),
    );
  }
}

/// All three of the Aura Ring's photodiodes side by side.
class AuraPanel extends StatelessWidget {
  const AuraPanel(this.lab, {super.key});
  final Lab lab;

  @override
  Widget build(BuildContext context) {
    TableRow row(String a, String b, String c) => TableRow(
      children: [
        for (final text in [a, b, c])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text(text, style: const TextStyle(fontSize: 13)),
          ),
      ],
    );
    return Panel(
      title: 'Aura Ring B.4 photodiodes',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Table(
            children: [
              row('', 'light', 'PI'),
              for (final (i, pd) in SensorLayout.aura.photodiodes.indexed)
                if (i < lab.allSignals.length && lab.allSignals[i] != null)
                  row(
                    pd.name,
                    formatSignal(lab.allSignals[i]!.dc),
                    '${(100 * lab.allSignals[i]!.perfusionIndex).toStringAsFixed(2)} %',
                  )
                else
                  row(pd.name, '—', '—'),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Positions read from HeyPCB\'s board file (MIT). The photodiodes sit '
            '3.6 mm along the finger from the LEDs, so they are off this '
            'cross-section. Drag the ring to turn it. Treated as point LEDs and '
            'bare chips; HeyPCB has not built or tested the ring.',
            style: TextStyle(color: muted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}
