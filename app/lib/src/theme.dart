import 'package:flutter/material.dart';
import 'package:hemotrace/hemotrace.dart';

const background = Color(0xFF07090D);
const surface = Color(0xFF10141B);
const line = Color(0xFF232A36);
const muted = Color(0xFF8A93A6);

Color lightColor(Wavelength w) => switch (w) {
  Wavelength.green => const Color(0xFF3BF08A),
  Wavelength.red => const Color(0xFFFF4D5E),
  Wavelength.infrared => const Color(0xFFB07CFF),
};

final theme = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: background,
  colorScheme: const ColorScheme.dark(
    primary: Color(0xFFE8ECF4),
    onPrimary: background,
    surface: surface,
  ),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: SegmentedButton.styleFrom(
      selectedBackgroundColor: const Color(0xFFE8ECF4),
      selectedForegroundColor: background,
      side: const BorderSide(color: line),
    ),
  ),
  sliderTheme: const SliderThemeData(trackHeight: 2),
  useMaterial3: true,
);
