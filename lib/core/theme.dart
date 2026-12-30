import 'package:flutter/material.dart' hide Icon, Icons;

/// One SIRAJ theme. The same 9 themes as the web app: each has its own
/// background picture and its own logo colour.
class SirajTheme {
  final String id, name;
  final bool dark;
  final Color bg,
      surface,
      surface2,
      border,
      text,
      muted,
      accent,
      accentBright,
      onAccent;
  final String bgAsset, logo;
  const SirajTheme({
    required this.id,
    required this.name,
    required this.dark,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accentBright,
    required this.onAccent,
    required this.bgAsset,
    required this.logo,
  });

  String get bgPath => 'assets/bg/$bgAsset.webp';
  String get logoPath => 'assets/logo/$logo.webp';
  String get logoSmallPath => 'assets/logo/$logo-sm.webp';
}

const kThemes = <SirajTheme>[
  const SirajTheme(
    id: 'night',
    name: 'Night',
    dark: true,
    bg: Color(0xFF070B12),
    surface: Color(0xFF0E1520),
    surface2: Color(0xFF141D2B),
    border: Color(0xFF1E2836),
    text: Color(0xFFF2EFE9),
    muted: Color(0xFF9AA5AE),
    accent: Color(0xFFC9A24B),
    accentBright: Color(0xFFE8C873),
    onAccent: Color(0xFF070B12),
    bgAsset: 'night',
    logo: 'default',
  ),
  const SirajTheme(
    id: 'emerald',
    name: 'Emerald',
    dark: true,
    bg: Color(0xFF04130E),
    surface: Color(0xFF07211A),
    surface2: Color(0xFF0C2D23),
    border: Color(0xFF174536),
    text: Color(0xFFE9F7F0),
    muted: Color(0xFF8DB5A3),
    accent: Color(0xFF22A66F),
    accentBright: Color(0xFF4BD69C),
    onAccent: Color(0xFF04130E),
    bgAsset: 'emerald',
    logo: 'default',
  ),
  const SirajTheme(
    id: 'gold',
    name: 'Gold',
    dark: true,
    bg: Color(0xFF110C03),
    surface: Color(0xFF1B1406),
    surface2: Color(0xFF261C09),
    border: Color(0xFF44340F),
    text: Color(0xFFFBF3DC),
    muted: Color(0xFFC2B184),
    accent: Color(0xFFD4A017),
    accentBright: Color(0xFFFFD45E),
    onAccent: Color(0xFF110C03),
    bgAsset: 'gold',
    logo: 'amber',
  ),
  const SirajTheme(
    id: 'glass',
    name: 'Glass',
    dark: true,
    bg: Color(0xFF0A1024),
    surface: Color(0xFF141C3A),
    surface2: Color(0xFF1C2750),
    border: Color(0xFF3B4C85),
    text: Color(0xFFF4F6FF),
    muted: Color(0xFFB8C2E3),
    accent: Color(0xFF67E8F9),
    accentBright: Color(0xFFA5F3FC),
    onAccent: Color(0xFF06101F),
    bgAsset: 'glass',
    logo: 'cyan',
  ),
  const SirajTheme(
    id: 'light',
    name: 'Light',
    dark: false,
    bg: Color(0xFFF5F7FA),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFE9EDF3),
    border: Color(0xFFC5CEDA),
    text: Color(0xFF151A22),
    muted: Color(0xFF4B5563),
    accent: Color(0xFF8A6516),
    accentBright: Color(0xFF6E4F0C),
    onAccent: Color(0xFFFFFFFF),
    bgAsset: 'light',
    logo: 'slate',
  ),
  const SirajTheme(
    id: 'cream',
    name: 'Cream',
    dark: false,
    bg: Color(0xFFF6F0E1),
    surface: Color(0xFFFBF7EC),
    surface2: Color(0xFFEBE2C9),
    border: Color(0xFFD0C196),
    text: Color(0xFF2B2A26),
    muted: Color(0xFF5A564A),
    accent: Color(0xFF7E5A12),
    accentBright: Color(0xFF664710),
    onAccent: Color(0xFFFFFFFF),
    bgAsset: 'cream',
    logo: 'bronze',
  ),
  const SirajTheme(
    id: 'lightgold',
    name: 'Light Gold',
    dark: false,
    bg: Color(0xFFFFF4D1),
    surface: Color(0xFFFFFAE8),
    surface2: Color(0xFFFBE7A6),
    border: Color(0xFFDDBE5C),
    text: Color(0xFF33260A),
    muted: Color(0xFF6B5514),
    accent: Color(0xFF855F04),
    accentBright: Color(0xFF6B4E04),
    onAccent: Color(0xFFFFFFFF),
    bgAsset: 'lightgold',
    logo: 'amber',
  ),
  const SirajTheme(
    id: 'green',
    name: 'Green',
    dark: false,
    bg: Color(0xFFEDF7F0),
    surface: Color(0xFFF8FCF9),
    surface2: Color(0xFFD9EEDF),
    border: Color(0xFF9FCBB0),
    text: Color(0xFF10281A),
    muted: Color(0xFF3E5E4B),
    accent: Color(0xFF17693F),
    accentBright: Color(0xFF0F5632),
    onAccent: Color(0xFFFFFFFF),
    bgAsset: 'green',
    logo: 'default',
  ),
  const SirajTheme(
    id: 'lightblue',
    name: 'Light Blue',
    dark: false,
    bg: Color(0xFFEAF3FB),
    surface: Color(0xFFF7FBFF),
    surface2: Color(0xFFD5E6F6),
    border: Color(0xFF9EC0E0),
    text: Color(0xFF0E2236),
    muted: Color(0xFF3F5E7C),
    accent: Color(0xFF1B62B3),
    accentBright: Color(0xFF0D4A94),
    onAccent: Color(0xFFFFFFFF),
    bgAsset: 'lightblue',
    logo: 'blue',
  ),
];

final ValueNotifier<String> themeId = ValueNotifier<String>('night');

SirajTheme themeById(String id) =>
    kThemes.firstWhere((t) => t.id == id, orElse: () => kThemes.first);
SirajTheme get currentTheme => themeById(themeId.value);

ThemeData buildTheme(SirajTheme t) {
  final b = t.dark ? Brightness.dark : Brightness.light;
  final base = ThemeData(brightness: b, useMaterial3: true);
  OutlineInputBorder ob(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c, width: w));
  return base.copyWith(
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: t.surface,
    colorScheme:
        ColorScheme.fromSeed(seedColor: t.accent, brightness: b).copyWith(
      primary: t.accent,
      onPrimary: t.onAccent,
      surface: t.surface,
      onSurface: t.text,
      outline: t.border,
      secondary: t.accentBright,
    ),
    textTheme: base.textTheme.apply(bodyColor: t.text, displayColor: t.text),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: t.text,
      centerTitle: true,
      titleTextStyle: TextStyle(
          fontFamily: 'serif',
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: t.accentBright),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surface.withOpacity(t.dark ? .55 : .75),
      border: ob(t.border.withOpacity(.7)),
      enabledBorder: ob(t.border.withOpacity(.7)),
      focusedBorder: ob(t.accent, 1.6),
      hintStyle: TextStyle(color: t.muted),
      labelStyle: TextStyle(color: t.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.accent,
        foregroundColor: t.onAccent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    ),
    bottomSheetTheme:
        const BottomSheetThemeData(backgroundColor: Colors.transparent),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.surface2,
      contentTextStyle: TextStyle(color: t.text),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.onAccent : t.muted),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? t.accent : t.border),
    ),
  );
}
