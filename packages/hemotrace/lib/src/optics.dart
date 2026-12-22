import 'dart:math' as math;

/// Tissue optical properties.
///
/// Sources: S. L. Jacques, "Optical properties of biological tissues: a
/// review", Phys. Med. Biol. 58 (2013) R37 for reduced scattering, melanin and
/// baseline absorption; S. Prahl's tabulated haemoglobin extinction at
/// omlc.org/spectra/hemoglobin. These are literature averages for modelling,
/// not measurements of any person.
enum Wavelength {
  green(530, 39956.8, 39036.4, 0.0),
  red(660, 319.6, 3226.56, 0.004),
  infrared(940, 1214.0, 693.44, 0.27);

  const Wavelength(this.nm, this.hbO2, this.hb, this.water);

  final int nm;

  /// Molar extinction, cm⁻¹/M.
  final double hbO2, hb;

  /// Water absorption, cm⁻¹.
  final double water;
}

/// Inputs that change absorption only, so they apply instantly.
class Physiology {
  const Physiology({
    this.melanin = 0.05,
    this.spo2 = 0.98,
    this.dermalBlood = 0.02,
    this.dermalPulse = 0.001,
    this.arterialBlood = 0.25,
    this.arterialPulse = 0.03,
  });

  /// Melanosome volume fraction of the epidermis, about 0.01 (very light) to
  /// 0.4 (very dark).
  final double melanin;

  /// Arterial oxygen saturation, 0–1.
  final double spo2;

  /// Blood volume fraction at diastole, and how much the pulse adds.
  final double dermalBlood, dermalPulse, arterialBlood, arterialPulse;
}

/// Scattering coefficient per region, mm⁻¹.
List<double> scatteringFor(Wavelength w, {double g = 0.9}) {
  double mus(double a, double b) => a * math.pow(w.nm / 500, -b) / (1 - g) / 10;
  final skin = mus(46.0, 1.421);
  return [skin, skin, mus(18.4, 0.672), mus(22.9, 0.716), mus(22.0, 0.660)];
}

/// Absorption per region at diastole or systole, mm⁻¹.
List<double> absorptionFor(
  Wavelength w,
  Physiology p, {
  required bool systole,
}) {
  final melanin = 6.6e11 * math.pow(w.nm, -3.33);
  final base = 0.244 + 85.3 * math.exp(-(w.nm - 154) / 66.2);

  double blood(double saturation) {
    // 150 g/L haemoglobin, 64,500 g/mol.
    final molar = 150 / 64500;
    return 2.303 * molar * (saturation * w.hbO2 + (1 - saturation) * w.hb);
  }

  final arterial = blood(p.spo2);
  double mix(double fraction) =>
      fraction * arterial + (1 - fraction) * (base + 0.6 * w.water);

  final epidermis = p.melanin * melanin + (1 - p.melanin) * base;
  final dermis = mix(p.dermalBlood + (systole ? p.dermalPulse : 0));
  final artery = mix(p.arterialBlood + (systole ? p.arterialPulse : 0));
  final subcutis = mix(0.005);
  final bone = base + 0.3 * w.water;
  return [
    for (final v in [epidermis, dermis, subcutis, bone, artery]) v / 10,
  ];
}
