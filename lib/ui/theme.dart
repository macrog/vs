import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/enums.dart';

// Retained for the app icon / splash artwork.
const brandNavy = Color(0xFF0A1A4F);

const _black = Color(0xFF000000);
const _white = Color(0xFFFFFFFF);

/// Side, rating and court colours, which differ per theme.
@immutable
class StatColors extends ThemeExtension<StatColors> {
  const StatColors({
    required this.us,
    required this.usContainer,
    required this.onUsContainer,
    required this.them,
    required this.themContainer,
    required this.onThemContainer,
    required this.neutral,
    required this.attack,
    required this.ratings,
    required this.inProgress,
    required this.onInProgress,
    required this.highlight,
    required this.court,
    required this.frontZone,
    required this.courtLine,
    required this.net,
    required this.discBorder,
    required this.discLabel,
    required this.discNumber,
    required this.serverRing,
    required this.nameplate,
    required this.nameplateBorder,
  });

  static const standard = StatColors(
    us: Color(0xFF166534),
    usContainer: Color(0xFFDCFCE7),
    onUsContainer: Color(0xFF14532D),
    them: Color(0xFFBA1A1A),
    themContainer: Color(0xFFFFDAD6),
    onThemContainer: Color(0xFF93000A),
    neutral: Color(0xFF5B5E6D),
    attack: Color(0xFF0037B0),
    ratings: [
      Color(0xFFBA1A1A),
      Color(0xFFF59E0B),
      Color(0xFF0037B0),
      Color(0xFF166534),
    ],
    inProgress: Color(0xFFF59E0B),
    onInProgress: _black,
    highlight: Color(0xFFFEF3C7),
    court: Color(0xFFFFCC80),
    frontZone: Color(0xFFFFB74D),
    courtLine: _white,
    net: Color(0xDD000000),
    discBorder: Color(0x8A000000),
    discLabel: Color(0x8A000000),
    discNumber: Color(0xDD000000),
    serverRing: Color(0xFFFF8F00),
    nameplate: Color(0xD9FFFFFF),
    nameplateBorder: Color(0x00000000),
  );

  static const dark = StatColors(
    us: Color(0xFF4ADE80),
    usContainer: Color(0xFF14532D),
    onUsContainer: Color(0xFFDCFCE7),
    them: Color(0xFFFF897D),
    themContainer: Color(0xFF690005),
    onThemContainer: Color(0xFFFFDAD6),
    neutral: Color(0xFF94A3B8),
    attack: Color(0xFFB7C4FF),
    ratings: [
      Color(0xFFFF897D),
      Color(0xFFF59E0B),
      Color(0xFFB7C4FF),
      Color(0xFF4ADE80),
    ],
    inProgress: Color(0xFFF59E0B),
    onInProgress: Color(0xFF0F1624),
    highlight: Color(0xFF212B3F),
    court: Color(0xFFFFCC80),
    frontZone: Color(0xFFFFB74D),
    courtLine: _white,
    net: Color(0xDD000000),
    discBorder: Color(0x8A000000),
    discLabel: Color(0x8A000000),
    discNumber: Color(0xDD000000),
    serverRing: Color(0xFFFF8F00),
    nameplate: Color(0xD9FFFFFF),
    nameplateBorder: Color(0x00000000),
  );

  final Color us;
  final Color usContainer;
  final Color onUsContainer;
  final Color them;
  final Color themContainer;
  final Color onThemContainer;

  /// Events with no winner, such as substitutions.
  final Color neutral;

  /// Attacks that kept the ball in play.
  final Color attack;

  /// Reception ratings 0..3.
  final List<Color> ratings;
  final Color inProgress;
  final Color onInProgress;

  /// Server disc fill and the set-decided panel.
  final Color highlight;
  final Color court;
  final Color frontZone;
  final Color courtLine;
  final Color net;
  final Color discBorder;
  final Color discLabel;
  final Color discNumber;
  final Color serverRing;
  final Color nameplate;
  final Color nameplateBorder;

  static StatColors of(BuildContext context) =>
      Theme.of(context).extension<StatColors>() ?? standard;

  Color side(Side? side) => switch (side) {
    Side.us => us,
    Side.them => them,
    null => neutral,
  };

  Color rating(int r) => ratings[r];

  @override
  StatColors copyWith() => this;

  @override
  StatColors lerp(StatColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

Color sideColor(BuildContext context, Side? side) =>
    StatColors.of(context).side(side);

Color ratingColor(BuildContext context, int rating) =>
    StatColors.of(context).rating(rating);

@immutable
class PlayerRolePalette extends ThemeExtension<PlayerRolePalette> {
  const PlayerRolePalette(this.colors);

  static const classic = PlayerRolePalette([
    Color(0xFF1E4FD8),
    Color(0xFF00695C),
    Color(0xFF6A1B9A),
    Color(0xFFC62828),
    Color(0xFF2E7D32),
    Color(0xFF37474F),
  ]);
  final List<Color> colors;

  Color color(PlayerRole role) => colors[role.index];

  @override
  PlayerRolePalette copyWith({List<Color>? colors}) =>
      PlayerRolePalette(colors ?? this.colors);

  @override
  PlayerRolePalette lerp(PlayerRolePalette? other, double t) {
    if (other == null) return this;
    return PlayerRolePalette([
      for (var i = 0; i < colors.length; i++)
        Color.lerp(colors[i], other.colors[i], t)!,
    ]);
  }
}

const courtAmber = Color(0xFFF59E0B);
const courtAmberSoft = Color(0xFFFEF3C7);

ThemeData buildTheme([AppThemeKind kind = AppThemeKind.light]) =>
    _courtPulseTheme(kind == AppThemeKind.dark);

ThemeData _courtPulseTheme(bool dark) {
  const white = Color(0xFFFFFFFF);
  const lightNav = Color(0xFF0F172A);
  const darkNav = Color(0xFF0F1624);
  final navSurface = dark ? darkNav : lightNav;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: dark ? const Color(0xFF2563EB) : const Color(0xFF1D4ED8),
        brightness: dark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: dark ? const Color(0xFFB7C4FF) : const Color(0xFF0037B0),
        onPrimary: dark ? const Color(0xFF002682) : white,
        primaryContainer: dark
            ? const Color(0xFF2563EB)
            : const Color(0xFF1D4ED8),
        onPrimaryContainer: white,
        secondary: courtAmber,
        onSecondary: navSurface,
        secondaryContainer: dark
            ? const Color(0xFF004C6E)
            : const Color(0xFFE5F2FF),
        onSecondaryContainer: dark
            ? const Color(0xFFE5F2FF)
            : const Color(0xFF00344D),
        tertiary: courtAmber,
        onTertiary: navSurface,
        tertiaryContainer: courtAmberSoft,
        onTertiaryContainer: const Color(0xFF472A00),
        error: dark ? const Color(0xFFFF897D) : const Color(0xFFBA1A1A),
        onError: dark ? const Color(0xFF690005) : white,
        errorContainer: dark
            ? const Color(0xFF690005)
            : const Color(0xFFFFDAD6),
        onErrorContainer: dark
            ? const Color(0xFFFFDAD6)
            : const Color(0xFF93000A),
        surface: dark ? const Color(0xFF0B0F19) : const Color(0xFFF5F6FA),
        onSurface: dark ? const Color(0xFFF1F5F9) : const Color(0xFF1A1B23),
        onSurfaceVariant: dark
            ? const Color(0xFF94A3B8)
            : const Color(0xFF5B5E6D),
        surfaceContainerLowest: dark
            ? const Color(0xFF131926)
            : const Color(0xFFFFFFFF),
        surfaceContainerLow: dark
            ? const Color(0xFF1A2233)
            : const Color(0xFFF0F1F8),
        surfaceContainer: dark
            ? const Color(0xFF212B3F)
            : const Color(0xFFE8E9F2),
        surfaceContainerHigh: dark
            ? const Color(0xFF2A354C)
            : const Color(0xFFE0E1EC),
        surfaceContainerHighest: dark
            ? const Color(0xFF2A354C)
            : const Color(0xFFE0E1EC),
        outline: dark ? const Color(0xFF64748B) : const Color(0xFF747686),
        outlineVariant: dark
            ? const Color(0xFF263147)
            : const Color(0xFFD5D7E4),
        inversePrimary: dark
            ? const Color(0xFF0037B0)
            : const Color(0xFFB7C4FF),
        surfaceTint: Colors.transparent,
      );
  bool selected(Set<WidgetState> states) =>
      states.contains(WidgetState.selected);
  final edge = BorderSide(color: scheme.outlineVariant);
  final shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(20),
    side: edge,
  );
  OutlineInputBorder inputBorder() => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: edge,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    extensions: [
      dark ? StatColors.dark : StatColors.standard,
      PlayerRolePalette.classic,
    ],
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: navSurface,
      indicatorColor: courtAmber,
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: selected(states) ? navSurface : const Color(0xFF94A3B8),
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: selected(states) ? courtAmber : const Color(0xFF94A3B8),
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      shape: shape,
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: inputBorder(),
      enabledBorder: inputBorder(),
      focusedBorder: inputBorder().copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      side: edge,
      shape: const StadiumBorder(),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      checkmarkColor: scheme.onSecondaryContainer,
      selectedColor: scheme.secondaryContainer,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: const StadiumBorder(),
      ),
    ),
  );
}

String fmtPct(double? v) => v == null ? S.dash : '${v.toStringAsFixed(1)}%';
String fmtAvg(double? v) => v == null ? S.dash : v.toStringAsFixed(2);
String _two(int n) => n.toString().padLeft(2, '0');
String fmtDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';
String fmtTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// Rounded to whole minutes, e.g. "26 min".
String fmtMinutes(Duration? d) {
  if (d == null) return S.dash;
  final minutes = (d.inSeconds / 60).round();
  return minutes == 0 ? '<1 min' : '$minutes min';
}
