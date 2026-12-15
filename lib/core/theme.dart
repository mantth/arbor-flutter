import 'package:material_ui/material_ui.dart';

import 'fonts.dart';

export 'fonts.dart';

/// Design tokens aligned 1:1 with ATeam Web (`frontend/src/index.css`).
/// Neutral low-chroma surfaces + soft steel blue accent (`#5272A2`).
class ATeamColors extends ThemeExtension<ATeamColors> {
  const ATeamColors({
    required this.canvas,
    required this.surface,
    required this.controlBg,
    required this.subtleHover,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentHover,
    required this.accentSoft,
    required this.accentSoftText,
    required this.emerald,
    required this.amber,
    required this.rose,
  });

  final Color canvas;
  final Color surface;
  final Color controlBg;
  final Color subtleHover;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentHover;
  final Color accentSoft;
  final Color accentSoftText;
  final Color emerald;
  final Color amber;
  final Color rose;

  static const light = ATeamColors(
    canvas: Color(0xFFF7F7F7), // slate-50
    surface: Color(0xFFFFFFFF), // white
    controlBg: Color(0xFFF3F3F3), // --control-bg
    subtleHover: Color(0xFFEFEFEF), // slate-100
    border: Color(0xFFE4E4E4), // slate-200
    textPrimary: Color(0xFF171717), // slate-900
    textSecondary: Color(0xFF525252), // slate-600
    textMuted: Color(0xFFA3A3A3), // slate-400
    accent: Color(0xFF5272A2), // indigo-600 (steel blue)
    accentHover: Color(0xFF455F88), // indigo-700
    accentSoft: Color(0xFFF4F8FC), // indigo-50
    accentSoftText: Color(0xFF455F88), // indigo-700
    emerald: Color(0xFF10B981),
    amber: Color(0xFFF59E0B),
    rose: Color(0xFFE11D48),
  );

  static const dark = ATeamColors(
    canvas: Color(0xFF111111), // slate-950
    surface: Color(0xFF181818), // slate-900
    controlBg: Color(0xFF242424), // --control-bg / slate-800
    subtleHover: Color(0xFF242424), // slate-800
    border: Color(0xFF262626), // slate-800
    textPrimary: Color(0xFFF5F5F5), // slate-100
    textSecondary: Color(0xFFD4D4D4), // slate-300
    textMuted: Color(0xFF737373), // slate-500
    accent: Color(0xFF5F7CAD), // indigo-500 (steel blue)
    accentHover: Color(0xFF87A1CB), // indigo-400
    accentSoft: Color(0xFF1E2430), // indigo-950
    accentSoftText: Color(0xFFB3C5DF), // indigo-300
    emerald: Color(0xFF10B981),
    amber: Color(0xFFF59E0B),
    rose: Color(0xFFFB7185),
  );

  static ATeamColors of(BuildContext context) {
    return Theme.of(context).extension<ATeamColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? dark : light);
  }

  @override
  ATeamColors copyWith({
    Color? canvas,
    Color? surface,
    Color? controlBg,
    Color? subtleHover,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentHover,
    Color? accentSoft,
    Color? accentSoftText,
    Color? emerald,
    Color? amber,
    Color? rose,
  }) {
    return ATeamColors(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      controlBg: controlBg ?? this.controlBg,
      subtleHover: subtleHover ?? this.subtleHover,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentHover: accentHover ?? this.accentHover,
      accentSoft: accentSoft ?? this.accentSoft,
      accentSoftText: accentSoftText ?? this.accentSoftText,
      emerald: emerald ?? this.emerald,
      amber: amber ?? this.amber,
      rose: rose ?? this.rose,
    );
  }

  @override
  ATeamColors lerp(covariant ThemeExtension<ATeamColors>? other, double t) {
    if (other is! ATeamColors) return this;
    return ATeamColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      controlBg: Color.lerp(controlBg, other.controlBg, t)!,
      subtleHover: Color.lerp(subtleHover, other.subtleHover, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentHover: Color.lerp(accentHover, other.accentHover, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentSoftText: Color.lerp(accentSoftText, other.accentSoftText, t)!,
      emerald: Color.lerp(emerald, other.emerald, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      rose: Color.lerp(rose, other.rose, t)!,
    );
  }
}

class ATeamTheme {
  static ThemeData light() {
    const c = ATeamColors.light;
    final scheme = ColorScheme.light(
      primary: c.accent,
      onPrimary: Colors.white,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: c.accentSoftText,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerHighest: c.controlBg,
      outline: c.border,
      outlineVariant: c.border,
      error: c.rose,
      onError: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      fontFamily: ATeamFonts.uiFamily,
      fontFamilyFallback: ATeamFonts.uiFallback,
      scaffoldBackgroundColor: c.canvas,
      dividerColor: c.border,
      extensions: const [ATeamColors.light],
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide.none,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.textPrimary,
        contentTextStyle: TextStyle(
          color: c.surface,
          fontSize: 12,
          fontFamily: ATeamFonts.uiFamily,
          fontFamilyFallback: ATeamFonts.uiFallback,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.accent,
        selectionColor: c.accent.withValues(alpha: 0.25),
        selectionHandleColor: c.accent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.controlBg,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF87A1CB), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textSecondary,
          side: BorderSide(color: c.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  static ThemeData dark() {
    const c = ATeamColors.dark;
    final scheme = ColorScheme.dark(
      primary: c.accent,
      onPrimary: Colors.white,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: c.accentSoftText,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      surfaceContainerHighest: c.controlBg,
      outline: c.border,
      outlineVariant: c.border,
      error: c.rose,
      onError: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: ATeamFonts.uiFamily,
      fontFamilyFallback: ATeamFonts.uiFallback,
      scaffoldBackgroundColor: c.canvas,
      dividerColor: c.border,
      extensions: const [ATeamColors.dark],
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide.none,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.textPrimary,
        contentTextStyle: TextStyle(
          color: c.surface,
          fontSize: 12,
          fontFamily: ATeamFonts.uiFamily,
          fontFamilyFallback: ATeamFonts.uiFallback,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: DividerThemeData(color: c.border, thickness: 1, space: 1),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: c.accent,
        selectionColor: c.accent.withValues(alpha: 0.25),
        selectionHandleColor: c.accent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.controlBg,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFF87A1CB), width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textSecondary,
          side: BorderSide(color: c.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}
