import 'package:hemotrace/hemotrace.dart';
import 'package:test/test.dart';

/// A hand-written board with the Aura optics' positions, not the real file.
const board = r'''
(kicad_pcb (version 20250000) (generator "test")
  (footprint "lib:led" (layer "F.Cu") (at 8.65 5)
    (property "Reference" "D2" (at 0 0 0)) (property "Value" "LED \"x\""))
  (footprint "lib:led" (layer "F.Cu") (at 11.55 5)
    (property "Reference" "D1") (property "Value" "SFH 7016"))
  (footprint "lib:pd" (layer "F.Cu") (at 7.2 1.4 90)
    (property "Reference" "PD1") (property "Value" "SFH 2704A"))
  (footprint "lib:pd" (layer "F.Cu") (at 10.1 1.4 90)
    (property "Reference" "PD2") (property "Value" "SFH 2704A"))
  (footprint "lib:pd" (layer "F.Cu") (at 13 1.4 90)
    (property "Reference" "PD3") (property "Value" "SFH 2704A"))
  (footprint "lib:r" (layer "B.Cu") (at 1 1)
    (property "Reference" "R1") (property "Value" "1k")))
''';

void main() {
  test('reads footprints, including quoted text with escapes', () {
    final f = readFootprints(board);
    expect(f, hasLength(6));
    expect(f.first.value, 'LED "x"');
    expect(f.last.layer, 'B.Cu');
  });

  test('wrapping the board gives the built-in Aura layout', () {
    final layout = layoutFromBoard(readFootprints(board), auraWrap);
    for (final (read, known) in [
      (layout.leds, SensorLayout.aura.leds),
      (layout.photodiodes, SensorLayout.aura.photodiodes),
    ]) {
      expect(read.map((o) => o.name), known.map((o) => o.name));
      for (var i = 0; i < read.length; i++) {
        expect(read[i].angle, closeTo(known[i].angle, 1e-5));
        expect(read[i].axial, closeTo(known[i].axial, 1e-9));
      }
    }
  });

  test('rejects broken or foreign files', () {
    for (final bad in [
      '',
      '(kicad_sch)',
      '(kicad_pcb',
      '(a))',
      '(kicad_pcb "',
    ]) {
      expect(() => readFootprints(bad), throwsFormatException, reason: bad);
    }
    expect(() => layoutFromBoard(const [], auraWrap), throwsFormatException);
  });

  test('a very deeply nested file does not overflow the stack', () {
    final deep = '(kicad_pcb ${'(' * 200000}${')' * 200000})';
    expect(readFootprints(deep), isEmpty);
  });
}
