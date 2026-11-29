import 'package:flutter/material.dart';

/// Tema do ClickDrive, claro e escuro, a partir da cor da marca.
class AppTema {
  AppTema._();

  static const corBase = Color(0xFF1E5AA8);

  static final claro = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: corBase),
  );

  static final escuro = ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: corBase,
      brightness: Brightness.dark,
    ),
  );
}
