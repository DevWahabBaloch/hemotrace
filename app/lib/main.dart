import 'package:flutter/material.dart';

import 'src/finger_view.dart';
import 'src/lab.dart';
import 'src/panels.dart';
import 'src/theme.dart';
import 'src/tracer.dart';

void main() => runApp(HemoTraceApp(tracer: Tracer.best()));

class HemoTraceApp extends StatefulWidget {
  const HemoTraceApp({super.key, required this.tracer, this.animate = true});

  final Tracer tracer;

  /// Turned off in widget tests, which wait for animations to stop.
  final bool animate;

  @override
  State<HemoTraceApp> createState() => _HemoTraceAppState();
}

class _HemoTraceAppState extends State<HemoTraceApp> {
  late final lab = Lab(widget.tracer);

  @override
  void dispose() {
    lab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'HemoTrace',
    theme: theme,
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final view = FingerView(lab: lab, animate: widget.animate);
            final panels = ListenableBuilder(
              listenable: lab,
              builder: (context, _) => Column(
                children: [
                  Readouts(lab),
                  Waveform(lab, animate: widget.animate),
                  Controls(lab),
                  lab.isAura ? AuraPanel(lab) : PlacementChart(lab),
                  const _Disclaimer(),
                ],
              ),
            );
            final header = _Header(lab);
            if (box.maxWidth >= 900) {
              return Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        header,
                        Expanded(child: view),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 360,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: panels,
                    ),
                  ),
                ],
              );
            }
            // Phones: the finger stays put while the panels scroll.
            return Column(
              children: [
                header,
                SizedBox(height: box.maxHeight * 0.46, child: view),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: panels,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header(this.lab);
  final Lab lab;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    child: ListenableBuilder(
      listenable: lab,
      builder: (context, _) {
        final traced = (lab.result?.launched ?? 0) / 1e6;
        final rate = lab.photonsPerSecond / 1e6;
        return Row(
          children: [
            const Text(
              'HemoTrace',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                lab.error ??
                    '${traced.toStringAsFixed(2)} M photons · '
                        '${rate.toStringAsFixed(1)} M/s · ${lab.tracer.name}',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  color: muted,
                  fontSize: 12,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(4),
    child: Text(
      'A physics model built from published average tissue values. It is a '
      'design aid, not a medical device, and measures nothing about you.',
      style: TextStyle(color: muted, fontSize: 11),
    ),
  );
}
