import 'dart:io';
import 'dart:math' as math;

import 'package:hemotrace/hemotrace.dart';
import 'package:hemotrace_metal/hemotrace_metal.dart';

/// Every LED and photodiode pair of the Aura Ring at 24 ring rotations.
/// Writes a CSV to the given path and prints a summary.
///
/// `dart run tool/aura.dart out.csv [photons per trace]`
Future<void> main(List<String> args) async {
  final photons = args.length > 1 ? int.parse(args[1]) : 2000000;
  const layout = SensorLayout.aura;
  const body = Physiology();
  const rotations = 24;
  final gpu = MetalEngine();
  final csv = StringBuffer(
    'wavelength_nm,rotation_deg,led,photodiode,dc,pi,pi_standard_error,photons\n',
  );
  final watch = Stopwatch()..start();
  var seed = 1;
  for (final w in Wavelength.values) {
    final dia = absorptionFor(w, body, systole: false);
    final sys = absorptionFor(w, body, systole: true);
    for (var r = 0; r < rotations; r++) {
      final turn = r * 2 * math.pi / rotations;
      for (final led in layout.leds) {
        final result = await gpu.run(
          FingerParams(
            scattering: scatteringFor(w),
            ledAngle: turn + led.angle,
            detectorOffset: layout.photodiodes.first.axial,
            detectorLength: SensorLayout.auraPhotodiodeLength,
            maxPath: 200,
          ),
          photons,
          seed: seed++,
        );
        for (final pd in layout.photodiodes) {
          final s = ppgSignal(
            result,
            ExitWindow.photodiode(
              turn + pd.angle,
              width: SensorLayout.auraPhotodiodeWidth,
            ),
            diastole: dia,
            systole: sys,
          );
          // Error of AC/DC, ignoring the correlation between the two, so it
          // overstates the noise.
          final error = s.dc > 0
              ? s.diastole.standardError / s.dc * s.perfusionIndex
              : 0.0;
          csv.writeln(
            '${w.nm},${r * 360 ~/ rotations},${led.name},${pd.name},'
            '${s.dc},${s.perfusionIndex},$error,${s.diastole.photons}',
          );
        }
      }
    }
  }
  gpu.dispose();
  File(args[0]).writeAsStringSync(csv.toString());
  print(
    '${(3 * rotations * layout.leds.length * photons / 1e6).round()} M photons '
    'in ${watch.elapsed.inSeconds} s',
  );
}
