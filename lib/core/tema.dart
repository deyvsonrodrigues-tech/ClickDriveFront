import 'package:flutter/material.dart';

/// Paleta do ClickDrive: vermelho suave como destaque e neutros quentes.
///
/// O vermelho fica para a marca e as ações; nunca é fundo de tela.
class AppCores {
  AppCores._();

  // Vermelho suave (marca)
  static const vermelho50 = Color(0xFFFDF2F2);
  static const vermelho100 = Color(0xFFFBE3E4);
  static const vermelho200 = Color(0xFFF3C9CC);
  static const vermelho400 = Color(0xFFE0626A);
  static const vermelho600 = Color(0xFFC4434C);
  static const vermelho700 = Color(0xFF9F3038);

  // Neutros
  static const fundo = Color(0xFFFAF8F6);
  static const superficie = Color(0xFFFFFFFF);
  static const superficieSuave = Color(0xFFF3EFEB);
  static const borda = Color(0xFFECE7E2);
  static const bordaForte = Color(0xFFE4DED8);
  static const textoApagado = Color(0xFFA39B95);
  static const textoSuave = Color(0xFF736C66);
  static const textoMedio = Color(0xFF4A4440);
  static const texto = Color(0xFF1F1B1A);

  // Status e feedback (sempre acompanhados de texto)
  static const ambarFundo = Color(0xFFFFF4E5);
  static const ambarTexto = Color(0xFF8A5300);
  static const ambar = Color(0xFFE9A23B);
  static const azulFundo = Color(0xFFEAF2FB);
  static const azulTexto = Color(0xFF24558F);
  static const verdeFundo = Color(0xFFE8F4EF);
  static const verdeTexto = Color(0xFF1F6B52);
  static const verde = Color(0xFF2F9573);
}

/// Medidas compartilhadas: raios, espaçamento e sombra.
class AppMedidas {
  AppMedidas._();

  static const raioControle = 12.0;
  static const raioCartao = 16.0;
  static const margemTela = 20.0;
  static const larguraMaxima = 720.0;

  static const sombraSutil = [
    BoxShadow(color: Color(0x0A1F1B1A), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0A1F1B1A), blurRadius: 16, offset: Offset(0, 6)),
  ];
}

/// Tema do ClickDrive, claro e escuro.
class AppTema {
  AppTema._();

  static const fonte = 'PlusJakartaSans';

  static final claro = _construir(
    const ColorScheme(
      brightness: Brightness.light,
      primary: AppCores.vermelho600,
      onPrimary: Colors.white,
      primaryContainer: AppCores.vermelho100,
      onPrimaryContainer: AppCores.vermelho700,
      secondary: AppCores.textoMedio,
      onSecondary: Colors.white,
      secondaryContainer: AppCores.vermelho50,
      onSecondaryContainer: AppCores.vermelho700,
      tertiary: AppCores.azulTexto,
      onTertiary: Colors.white,
      tertiaryContainer: AppCores.azulFundo,
      onTertiaryContainer: AppCores.azulTexto,
      error: Color(0xFFB42318),
      onError: Colors.white,
      errorContainer: Color(0xFFFDECEA),
      onErrorContainer: Color(0xFF8A1C13),
      surface: AppCores.superficie,
      onSurface: AppCores.texto,
      onSurfaceVariant: AppCores.textoSuave,
      surfaceContainerLowest: AppCores.superficie,
      surfaceContainerLow: AppCores.fundo,
      surfaceContainer: AppCores.fundo,
      surfaceContainerHigh: AppCores.superficieSuave,
      surfaceContainerHighest: AppCores.superficieSuave,
      outline: AppCores.bordaForte,
      outlineVariant: AppCores.borda,
      inverseSurface: AppCores.texto,
      onInverseSurface: AppCores.fundo,
      inversePrimary: AppCores.vermelho200,
    ),
    fundo: AppCores.fundo,
  );

  static final escuro = _construir(
    ColorScheme.fromSeed(
      seedColor: AppCores.vermelho600,
      brightness: Brightness.dark,
    ).copyWith(primary: AppCores.vermelho400, onPrimary: AppCores.texto),
    fundo: const Color(0xFF161312),
  );

  static ThemeData _construir(ColorScheme cores, {required Color fundo}) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: cores,
      fontFamily: fonte,
    );
    final texto = base.textTheme;
    final controle = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppMedidas.raioControle),
    );
    const tamanhoBotao = Size(64, 48);
    const textoBotao = TextStyle(
      fontFamily: fonte,
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );

    return base.copyWith(
      scaffoldBackgroundColor: fundo,
      textTheme: texto.copyWith(
        headlineMedium: texto.headlineMedium?.copyWith(
          fontSize: 30,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
        ),
        headlineSmall: texto.headlineSmall?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        titleLarge: texto.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: texto.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: texto.bodyLarge?.copyWith(fontSize: 15, height: 1.45),
        bodyMedium: texto.bodyMedium?.copyWith(fontSize: 14, height: 1.45),
        labelSmall: texto.labelSmall?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: fundo,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: texto.titleLarge?.copyWith(
          fontFamily: fonte,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: cores.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: cores.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppMedidas.raioCartao),
          side: BorderSide(color: cores.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: tamanhoBotao,
          shape: controle,
          textStyle: textoBotao,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: tamanhoBotao,
          shape: controle,
          textStyle: textoBotao,
          foregroundColor: cores.onSurface,
          side: BorderSide(color: cores.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          shape: controle,
          textStyle: textoBotao,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cores.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppMedidas.raioControle),
          borderSide: BorderSide(color: cores.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppMedidas.raioControle),
          borderSide: BorderSide(color: cores.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppMedidas.raioControle),
          borderSide: BorderSide(color: cores.primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: WidgetStateBorderSide.resolveWith(
          (estados) => BorderSide(
            color: estados.contains(WidgetState.selected)
                ? AppCores.vermelho200
                : cores.outline,
          ),
        ),
        backgroundColor: cores.surface,
        selectedColor: cores.secondaryContainer,
        showCheckmark: false,
        labelStyle: TextStyle(
          fontFamily: fonte,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: cores.onSurface,
        ),
        secondaryLabelStyle: TextStyle(
          fontFamily: fonte,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: cores.onSecondaryContainer,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      ),
      dividerTheme: DividerThemeData(
        color: cores.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: controle,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cores.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
    );
  }
}
