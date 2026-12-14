import 'package:flutter/material.dart';

/// Colores de la app que dependen del modo claro/oscuro (estados de dinero,
/// plazos y la tarjeta destacada). Se leen con `context.colores`.
@immutable
class ColoresApp extends ThemeExtension<ColoresApp> {
  const ColoresApp({
    required this.positivo,
    required this.negativo,
    required this.parcial,
    required this.neutro,
    required this.destacadoFondo,
    required this.destacadoTexto,
    required this.destacadoSuave,
  });

  final Color positivo; // pagado, ingreso, al día
  final Color negativo; // debe, egreso, vencida
  final Color parcial; // abonado, urgente
  final Color neutro; // sin plazo, informativo
  final Color destacadoFondo; // tarjeta grande de saldo
  final Color destacadoTexto;
  final Color destacadoSuave; // textos secundarios dentro de la tarjeta

  @override
  ColoresApp copyWith({
    Color? positivo,
    Color? negativo,
    Color? parcial,
    Color? neutro,
    Color? destacadoFondo,
    Color? destacadoTexto,
    Color? destacadoSuave,
  }) => ColoresApp(
    positivo: positivo ?? this.positivo,
    negativo: negativo ?? this.negativo,
    parcial: parcial ?? this.parcial,
    neutro: neutro ?? this.neutro,
    destacadoFondo: destacadoFondo ?? this.destacadoFondo,
    destacadoTexto: destacadoTexto ?? this.destacadoTexto,
    destacadoSuave: destacadoSuave ?? this.destacadoSuave,
  );

  @override
  ColoresApp lerp(ColoresApp? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return ColoresApp(
      positivo: l(positivo, other.positivo),
      negativo: l(negativo, other.negativo),
      parcial: l(parcial, other.parcial),
      neutro: l(neutro, other.neutro),
      destacadoFondo: l(destacadoFondo, other.destacadoFondo),
      destacadoTexto: l(destacadoTexto, other.destacadoTexto),
      destacadoSuave: l(destacadoSuave, other.destacadoSuave),
    );
  }
}

extension ColoresContexto on BuildContext {
  ColoresApp get colores => Theme.of(this).extension<ColoresApp>()!;
}

/// Paleta "libreta de cobros": tinta verde sobre papel (claro) y verde noche (oscuro).
/// Un solo acento (esmeralda) para lo que suma: cobrado, pagado, acción principal.
final temaClaro = _construir(
  brillo: Brightness.light,
  primario: const Color(0xFF12805C),
  fondo: const Color(0xFFF4F6F3),
  superficie: Colors.white,
  superficieSuave: const Color(0xFFEDF1EE),
  borde: const Color(0xFFE1E7E3),
  texto: const Color(0xFF13201B),
  textoSuave: const Color(0xFF5F6E67),
  colores: const ColoresApp(
    positivo: Color(0xFF13804F),
    negativo: Color(0xFFC2362F),
    parcial: Color(0xFFB4610B),
    neutro: Color(0xFF5F6E67),
    destacadoFondo: Color(
      0xFF13201B,
    ), // tinta: la cifra principal resalta sobre el papel
    destacadoTexto: Color(0xFFF4F6F3),
    destacadoSuave: Color(0xFF9DB8AC),
  ),
);

final temaOscuro = _construir(
  brillo: Brightness.dark,
  primario: const Color(0xFF3FD49B),
  fondo: const Color(0xFF0E1412),
  superficie: const Color(0xFF161E1B),
  superficieSuave: const Color(0xFF1D2723),
  borde: const Color(0xFF25312C),
  texto: const Color(0xFFEEF3F0),
  textoSuave: const Color(0xFF93A39B),
  colores: const ColoresApp(
    positivo: Color(0xFF4FD69C),
    negativo: Color(0xFFFF8A80),
    parcial: Color(0xFFF5B94F),
    neutro: Color(0xFF93A39B),
    destacadoFondo: Color(0xFF1A4A3A), // esmeralda profundo
    destacadoTexto: Color(0xFFF2FBF6),
    destacadoSuave: Color(0xFFA6D9C3),
  ),
);

/// Cifras de dinero con ancho fijo para que se alineen en columnas.
const cifras = [FontFeature.tabularFigures()];

ThemeData _construir({
  required Brightness brillo,
  required Color primario,
  required Color fondo,
  required Color superficie,
  required Color superficieSuave,
  required Color borde,
  required Color texto,
  required Color textoSuave,
  required ColoresApp colores,
}) {
  final oscuro = brillo == Brightness.dark;
  final esquema = ColorScheme.fromSeed(seedColor: primario, brightness: brillo)
      .copyWith(
        primary: primario,
        onPrimary: oscuro ? const Color(0xFF06261A) : Colors.white,
        primaryContainer: primario.withValues(alpha: oscuro ? 0.22 : 0.12),
        onPrimaryContainer: oscuro ? primario : const Color(0xFF0B5A40),
        secondaryContainer: primario.withValues(alpha: oscuro ? 0.22 : 0.12),
        onSecondaryContainer: oscuro ? primario : const Color(0xFF0B5A40),
        surface: superficie,
        onSurface: texto,
        onSurfaceVariant: textoSuave,
        outline: borde,
        outlineVariant: borde,
        surfaceContainerLowest: superficie,
        surfaceContainerLow: superficie,
        surfaceContainer: superficie,
        surfaceContainerHigh: superficieSuave,
        surfaceContainerHighest: superficieSuave,
        error: colores.negativo,
      );

  final base =
      (oscuro
              ? Typography.material2021().white
              : Typography.material2021().black)
          .apply(bodyColor: texto, displayColor: texto);
  TextStyle? t(
    TextStyle? s, {
    double? size,
    FontWeight? w,
    double? ls,
    Color? c,
    double? h,
  }) => s?.copyWith(
    fontSize: size,
    fontWeight: w,
    letterSpacing: ls,
    color: c,
    height: h,
    fontFeatures: cifras,
  );
  final texto2 = base.copyWith(
    displaySmall: t(
      base.displaySmall,
      size: 36,
      w: FontWeight.w700,
      ls: -1.2,
      h: 1.1,
    ),
    headlineSmall: t(
      base.headlineSmall,
      size: 26,
      w: FontWeight.w700,
      ls: -0.6,
    ),
    titleLarge: t(base.titleLarge, size: 19, w: FontWeight.w700, ls: -0.2),
    titleMedium: t(base.titleMedium, size: 16, w: FontWeight.w600, ls: -0.1),
    titleSmall: t(
      base.titleSmall,
      size: 14,
      w: FontWeight.w600,
      ls: 0,
      c: textoSuave,
    ),
    bodyLarge: t(base.bodyLarge, size: 16, ls: 0),
    bodyMedium: t(base.bodyMedium, size: 14.5, ls: 0),
    bodySmall: t(base.bodySmall, size: 13, ls: 0, c: textoSuave),
    labelLarge: t(base.labelLarge, size: 14, w: FontWeight.w600, ls: 0),
    labelMedium: t(base.labelMedium, size: 12.5, w: FontWeight.w600, ls: 0),
    labelSmall: t(base.labelSmall, size: 11.5, w: FontWeight.w600, ls: 0.1),
  );

  final r16 = BorderRadius.circular(16);
  final r20 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(20));
  final r12 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));

  return ThemeData(
    useMaterial3: true,
    brightness: brillo,
    colorScheme: esquema,
    textTheme: texto2,
    scaffoldBackgroundColor: fondo,
    canvasColor: fondo,
    extensions: [colores],
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: fondo,
      foregroundColor: texto,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      centerTitle: false,
      toolbarHeight: 64,
      titleSpacing: 20,
      titleTextStyle: texto2.headlineSmall,
    ),
    cardTheme: CardThemeData(
      color: superficie,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: r20.copyWith(side: BorderSide(color: borde)),
      clipBehavior: Clip.antiAlias,
    ),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
      iconColor: textoSuave,
      collapsedIconColor: textoSuave,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: textoSuave,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      minVerticalPadding: 12,
      titleTextStyle: texto2.titleMedium,
      subtitleTextStyle: texto2.bodySmall,
    ),
    dividerTheme: DividerThemeData(color: borde, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: superficie,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: texto2.bodyLarge?.copyWith(color: textoSuave),
      border: OutlineInputBorder(
        borderRadius: r16,
        borderSide: BorderSide(color: borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: r16,
        borderSide: BorderSide(color: borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: r16,
        borderSide: BorderSide(color: primario, width: 1.6),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: r12,
        minimumSize: const Size(0, 44),
        textStyle: texto2.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: r12,
        minimumSize: const Size(0, 44),
        side: BorderSide(color: borde),
        foregroundColor: texto,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: r12, textStyle: texto2.labelLarge),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: r12,
        side: BorderSide(color: borde),
        backgroundColor: superficie,
        foregroundColor: textoSuave,
        selectedBackgroundColor: esquema.primaryContainer,
        selectedForegroundColor: esquema.onPrimaryContainer,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: borde),
      backgroundColor: superficie,
      selectedColor: esquema.primaryContainer,
      labelStyle: texto2.labelMedium,
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: BorderSide(color: textoSuave, width: 1.6),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primario,
      linearTrackColor: superficieSuave,
      linearMinHeight: 6,
      borderRadius: BorderRadius.circular(3),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: primario,
      foregroundColor: esquema.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle: texto2.labelLarge,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: superficie,
      surfaceTintColor: Colors.transparent,
      indicatorColor: esquema.primaryContainer,
      height: 68,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => texto2.labelSmall?.copyWith(
          color: s.contains(WidgetState.selected) ? texto : textoSuave,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? esquema.onPrimaryContainer
              : textoSuave,
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: texto,
      unselectedLabelColor: textoSuave,
      labelStyle: texto2.labelLarge,
      unselectedLabelStyle: texto2.labelLarge,
      indicatorSize: TabBarIndicatorSize.tab,
      indicator: BoxDecoration(
        color: oscuro ? const Color(0xFF2B3833) : superficie,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borde),
      ),
      dividerColor: Colors.transparent,
      splashBorderRadius: BorderRadius.circular(10),
    ),
    dialogTheme: DialogThemeData(backgroundColor: superficie, shape: r20),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: superficie,
      showDragHandle: true,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: r12,
    ),
  );
}
