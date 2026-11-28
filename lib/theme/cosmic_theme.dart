import 'package:material_ui/material_ui.dart';

/// Curated Material You tonal seeds tuned for a refined ColorOS aesthetic.
enum CosmicAccent {
  oplusBlue('Oplus Blue', Color(0xFF2563EB)),
  jadeTeal('Jade Teal', Color(0xFF0D9488)),
  amberQuartz('Amber Quartz', Color(0xFFD97706)),
  coralCrimson('Coral Red', Color(0xFFD93848)),
  slateGraphite('Graphite', Color(0xFF475569));

  const CosmicAccent(this.label, this.seed);
  final String label;
  final Color seed;
}

class CosmicTheme {
  CosmicTheme._();

  static const double cardRadius = 24;
  static const double tileRadius = 16;
  static const double pagePadding = 16;

  static ThemeData build({
    required Brightness brightness,
    required CosmicAccent accent,
  }) {
    final isDark = brightness == Brightness.dark;
    final baseScheme = ColorScheme.fromSeed(
      seedColor: accent.seed,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.tonalSpot,
    );

    // Refine canvas & card surfaces for ColorOS 15-style clean contrast:
    // soft warm-neutral off-white in light mode, deep slate-charcoal in dark mode.
    final scheme = baseScheme.copyWith(
      surface: isDark ? const Color(0xFF101318) : const Color(0xFFF5F6F9),
      surfaceContainerLowest: isDark
          ? const Color(0xFF0B0E12)
          : const Color(0xFFFFFFFF),
      surfaceContainerLow: isDark
          ? const Color(0xFF161A21)
          : const Color(0xFFFFFFFF),
      surfaceContainer: isDark
          ? const Color(0xFF1C212A)
          : const Color(0xFFF0F2F6),
      surfaceContainerHigh: isDark
          ? const Color(0xFF232934)
          : const Color(0xFFE7EBF2),
      surfaceContainerHighest: isDark
          ? const Color(0xFF2B3240)
          : const Color(0xFFDFE4EE),
    );

    final baseText = isDark
        ? Typography.material2021().white
        : Typography.material2021().black;

    final textTheme = baseText.copyWith(
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        color: scheme.onSurface,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        color: scheme.onSurface,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
        height: 1.35,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: scheme.onSurfaceVariant,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(
              alpha: isDark ? 0.35 : 0.45,
            ),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 70,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            fontSize: 12,
            letterSpacing: 0.1,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? scheme.onSurface : scheme.onSurfaceVariant,
          );
        }),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return scheme.outline.withValues(alpha: 0.35);
        }),
        trackOutlineWidth: const WidgetStatePropertyAll(1.2),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: scheme.primary,
        inactiveTrackColor: scheme.surfaceContainerHighest,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.14),
        tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 2.2),
        activeTickMarkColor: scheme.onPrimary.withValues(alpha: 0.7),
        inactiveTickMarkColor: scheme.onSurfaceVariant.withValues(alpha: 0.35),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.comfortable,
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.55)),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.primaryContainer;
            }
            return scheme.surfaceContainer;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return scheme.onPrimaryContainer;
            }
            return scheme.onSurfaceVariant;
          }),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: isDark ? 0.28 : 0.42),
        thickness: 1,
        space: 1,
      ),
    );
  }
}
