import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hemotrace/hemotrace.dart';
import 'package:hemotrace_app/main.dart';
import 'package:hemotrace_app/src/lab.dart';
import 'package:hemotrace_app/src/tracer.dart';

/// Small, synchronous runs of the real engine, so tests need no GPU and no
/// isolates.
class InlineTracer extends Tracer {
  int runs = 0;

  @override
  String get name => 'test';
  @override
  int get target => 3000;
  @override
  int get batch => 1500;

  @override
  Future<SimResult> trace(SimParams params, int photons, int firstSeed) async {
    runs++;
    return simulate(params, photons, seed: firstSeed);
  }

  @override
  Future<List<List<double>>> trails(SimParams p, ExitWindow w) async =>
      detectedTrails(p, w, count: 2, maxPhotons: 300);
}

void main() {
  Future<void> settle() async {
    for (var i = 0; i < 30; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('only LED position and colour cause a new trace', () async {
    final tracer = InlineTracer();
    final lab = Lab(tracer);
    await settle();
    expect(lab.busy, isFalse);
    // Green, red and infrared, two batches each.
    expect(tracer.runs, 6);

    lab.setMelanin(0.3);
    lab.setSpo2(0.9);
    lab.setDetector(0, 0.3);
    expect(tracer.runs, 6);

    lab.setWavelength(Wavelength.red);
    await settle();
    expect(tracer.runs, 6, reason: 'red was already traced');

    lab.setLedAngle(0.2);
    await settle();
    // Only the colour on screen (red) and infrared, not green.
    expect(tracer.runs, 10);
    lab.dispose();
  });

  test('turning the ring moves the LED and photodiodes together', () {
    final lab = Lab(InlineTracer());
    final gap = lab.detectors[0] - lab.ledAngle;
    lab.rotateRing(0.5);
    expect(lab.detectors[0] - lab.ledAngle, closeTo(gap, 1e-9));
    lab.dispose();
  });

  test('a photodiode cannot sit on the LED', () {
    final lab = Lab(InlineTracer());
    lab.setDetector(0, 0.01);
    expect(lab.detectors[0], closeTo(Lab.minSeparation, 1e-9));
    lab.setLedAngle(lab.detectors[1]);
    expect(
      (lab.detectors[1] - lab.ledAngle).abs(),
      greaterThanOrEqualTo(Lab.minSeparation - 1e-9),
    );
    lab.dispose();
  });

  test('the Aura layout is rigid and restores the free design', () async {
    final lab = Lab(InlineTracer());
    lab.setDetector(0, 1.0);
    final free = [...lab.detectors];

    lab.setDesign(Design.aura);
    await settle();
    expect(lab.detectors, hasLength(3));
    expect(lab.allSignals, hasLength(3));

    double gap(int i) => lab.detectors[i] - lab.ledAngle;
    final before = [gap(0), gap(1), gap(2)];
    lab.setDetector(2, 1.2);
    expect(lab.detectors[2], closeTo(1.2, 1e-9));
    for (var i = 0; i < 3; i++) {
      expect(gap(i), closeTo(before[i], 1e-9));
    }

    // The other LED is elsewhere on the same, unmoved ring.
    final pds = [...lab.detectors];
    lab.setLed(1);
    for (var i = 0; i < 3; i++) {
      expect(lab.detectors[i], closeTo(pds[i], 1e-9));
    }

    lab.setDesign(Design.free);
    expect(lab.detectors, free);
    lab.dispose();
  });

  testWidgets('switches to the Aura Ring on a phone', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      HemoTraceApp(tracer: InlineTracer(), animate: false),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Aura Ring'));
    await tester.tap(find.text('Aura Ring'));
    await tester.pumpAndSettle();
    expect(find.text('AURA RING B.4 PHOTODIODES'), findsOneWidget);
    expect(find.text('LED D2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final size in const [Size(1300, 850), Size(390, 844)]) {
    testWidgets('lays out at ${size.width.round()} wide', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        HemoTraceApp(tracer: InlineTracer(), animate: false),
      );
      await tester.pumpAndSettle();
      expect(find.text('HemoTrace'), findsOneWidget);
      expect(find.text('530 nm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
