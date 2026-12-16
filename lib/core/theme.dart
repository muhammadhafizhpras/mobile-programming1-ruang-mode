import 'package:flutter/material.dart';

/// Palet "buku nota toko": tinta pulpen biru di atas kertas putih,
/// garis cetak merah nota, dan lembar salinan kuning untuk dokumen uang.
class AppColors {
  /// Tinta pulpen — aksi utama, pilihan aktif, teks penekanan.
  static const ink = Color(0xFF2236A0);
  static const inkSoft = Color(0xFFE6E9F7);

  /// Teks utama & sekunder.
  static const text = Color(0xFF151A30);
  static const muted = Color(0xFF5A607A);
  static const faint = Color(0xFF8A8FA6);

  /// Kertas & garis.
  static const paper = Colors.white;
  static const ground = Color(0xFFF4F5F8);
  static const rule = Color(0xFFE2E4EB);
  static const ruleStrong = Color(0xFFC9CCD8);

  /// Merah cetakan formulir nota — garis kolom, nomor seri, harga coret, stempel.
  static const notaRed = Color(0xFFC23D29);
  static const notaRule = Color(0xFFE7A397);

  /// Lembar salinan kuning (NCR) untuk ringkasan uang.
  static const copyYellow = Color(0xFFFFF4C2);
  static const copyRule = Color(0xFFE6D488);

  /// Warna status.
  static const success = Color(0xFF1C7443);
  static const warning = Color(0xFF9A5B00);
  static const danger = Color(0xFFB3261E);
}

const _sans = 'Archivo';
const condensedFont = 'ArchivoCondensed';

/// Gaya label kolom formulir: huruf kapital rapat, sedikit renggang.
TextStyle formLabel({double size = 12, Color color = AppColors.muted, FontWeight weight = FontWeight.w700}) =>
    TextStyle(fontFamily: condensedFont, fontSize: size, fontWeight: weight, letterSpacing: 0.9, color: color, height: 1.2);

/// Angka tabular agar nominal rata di kolom.
const tabular = [FontFeature.tabularFigures()];

ThemeData buildTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.ink,
    onPrimary: Colors.white,
    primaryContainer: AppColors.inkSoft,
    onPrimaryContainer: AppColors.ink,
    secondary: AppColors.notaRed,
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFFBE4DF),
    onSecondaryContainer: Color(0xFF6E1E12),
    tertiary: Color(0xFF7A6200),
    onTertiary: Colors.white,
    tertiaryContainer: AppColors.copyYellow,
    onTertiaryContainer: Color(0xFF3D3100),
    error: AppColors.danger,
    onError: Colors.white,
    surface: AppColors.paper,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: AppColors.ground,
    surfaceContainer: AppColors.ground,
    surfaceContainerHigh: Color(0xFFEDEEF3),
    surfaceContainerHighest: Color(0xFFE6E8EE),
    outline: AppColors.ruleStrong,
    outlineVariant: AppColors.rule,
  );

  const radius = BorderRadius.all(Radius.circular(4));
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: _sans);

  final text = base.textTheme
      .copyWith(
        headlineMedium: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.4, height: 1.15),
        headlineSmall: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -0.3, height: 1.2),
        titleLarge: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.2),
        titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        titleSmall: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        bodyLarge: const TextStyle(fontSize: 16, height: 1.45),
        bodyMedium: const TextStyle(fontSize: 14, height: 1.45),
        bodySmall: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.muted),
        labelLarge: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, letterSpacing: 0.1),
      )
      .apply(fontFamily: _sans, bodyColor: AppColors.text, displayColor: AppColors.text);

  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: AppColors.paper,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.paper,
      foregroundColor: AppColors.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 16,
      titleTextStyle: text.titleLarge,
      shape: const Border(bottom: BorderSide(color: AppColors.rule)),
    ),
    cardTheme: const CardThemeData(
      color: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: AppColors.rule)),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.rule, space: 1, thickness: 1),
    listTileTheme: const ListTileThemeData(
      iconColor: AppColors.muted,
      contentPadding: EdgeInsets.symmetric(horizontal: 16),
      minVerticalPadding: 12,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: false,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      labelStyle: const TextStyle(color: AppColors.muted),
      floatingLabelStyle: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w600),
      hintStyle: const TextStyle(color: AppColors.faint),
      helperStyle: const TextStyle(color: AppColors.muted, fontSize: 12.5),
      prefixIconColor: AppColors.muted,
      border: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.ruleStrong)),
      enabledBorder:
          const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.ruleStrong)),
      focusedBorder: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.ink, width: 2)),
      errorBorder: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.danger)),
      focusedErrorBorder:
          const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.danger, width: 2)),
      disabledBorder: const OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: AppColors.rule)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: text.labelLarge,
        disabledBackgroundColor: const Color(0xFFDDE0E8),
        disabledForegroundColor: AppColors.faint,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: AppColors.ink,
        shape: const RoundedRectangleBorder(borderRadius: radius),
        side: const BorderSide(color: AppColors.ruleStrong),
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: AppColors.ink,
        shape: const RoundedRectangleBorder(borderRadius: radius),
        textStyle: text.labelLarge?.copyWith(fontSize: 14),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.ink,
      foregroundColor: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(6))),
    ),
    chipTheme: ChipThemeData(
      shape: const RoundedRectangleBorder(borderRadius: radius),
      side: const BorderSide(color: AppColors.ruleStrong),
      backgroundColor: AppColors.paper,
      selectedColor: AppColors.ink,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        fontFamily: _sans,
        fontWeight: FontWeight.w600,
        fontSize: 14,
        color: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.white
              : (s.contains(WidgetState.disabled) ? AppColors.faint : AppColors.text),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      showCheckmark: false,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: radius)),
        side: const WidgetStatePropertyAll(BorderSide(color: AppColors.ruleStrong)),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.ink : null),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.text,
        ),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: _sans, fontWeight: FontWeight.w600)),
        minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      indicatorColor: AppColors.inkSoft,
      indicatorShape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(6))),
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: _sans,
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? AppColors.ink : AppColors.muted,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? AppColors.ink : AppColors.muted),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      actionTextColor: const Color(0xFFB9C3FF),
      contentTextStyle: const TextStyle(fontFamily: _sans, color: Colors.white, fontSize: 14),
      shape: const RoundedRectangleBorder(borderRadius: radius),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
      titleTextStyle: text.titleLarge,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.ink : null),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.ink, linearTrackColor: AppColors.rule),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: AppColors.ink,
      selectionColor: Color(0x332236A0),
      selectionHandleColor: AppColors.ink,
    ),
    badgeTheme: const BadgeThemeData(backgroundColor: AppColors.notaRed, textColor: Colors.white),
    popupMenuTheme: const PopupMenuThemeData(
      color: AppColors.paper,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: radius, side: BorderSide(color: AppColors.rule)),
    ),
  );
}
