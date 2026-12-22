import 'dart:io';

import 'package:hemotrace/hemotrace.dart';

/// Prints the optics of a board wrapped into a ring.
///
/// `dart run tool/import_kicad.dart board.kicad_pcb [anchorX radius]`
/// The defaults are the Aura Ring's wrap.
void main(List<String> args) {
  if (args.length != 1 && args.length != 3) {
    stderr.writeln(
      'usage: import_kicad.dart <board.kicad_pcb> [anchorX radius]',
    );
    exit(64);
  }
  final wrap = args.length == 3
      ? FlexWrap(anchorX: double.parse(args[1]), radius: double.parse(args[2]))
      : auraWrap;
  final footprints = readFootprints(File(args[0]).readAsStringSync());
  final layout = layoutFromBoard(footprints, wrap);
  print('${footprints.length} footprints');
  for (final o in [...layout.leds, ...layout.photodiodes]) {
    print(
      '${o.name.padRight(4)} angle ${o.angle.toStringAsFixed(6)} rad  '
      'axial ${o.axial.toStringAsFixed(2)} mm',
    );
  }
}
