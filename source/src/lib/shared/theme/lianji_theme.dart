import 'package:flutter/material.dart';

import 'lianji_tokens.dart';
import 'lianji_typography.dart';

abstract final class LianjiTheme {
  static ThemeData get lightTheme {
    const ink = Color(0xFF333333);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF5F5F7),
      primaryColor: LianjiTokens.pinkDeep,
      fontFamily: '.AppleSystemUIFont',
      textTheme: LianjiTypography.textTheme(ink: ink),
      colorScheme: ColorScheme.light(
        primary: LianjiTokens.pinkDeep,
        secondary: LianjiTokens.purple,
        surface: Colors.white,
        onPrimary: Colors.white,
        onSurface: ink,
      ),
    );
  }
}
