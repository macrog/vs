import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/enums.dart';

// Brand palette taken from the app icon / splash artwork.
const brandNavy = Color(0xFF0A1A4F);
const brandBlue = Color(0xFF1E4FD8);
const brandGold = Color(0xFFFFB300);

const _black = Color(0xFF000000);
const _white = Color(0xFFFFFFFF);
const _signalYellow = Color(0xFFFFD600);

/// Side, rating and court colours, which differ per theme.
@immutable
class StatColors extends ThemeExtension<StatColors> {
  const StatColors({
    required this.us,
    required this.them,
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
    us: Color(0xFF2E7D32),
    them: Color(0xFFC62828),
    neutral: Color(0xFF607D8B),
    attack: Color(0xFF3F51B5),
    ratings: [Color(0xFFC62828), Color(0xFFEF6C00), Color(0xFF7CB342), Color(0xFF2E7D32)],
    inProgress: Color(0xFFFFC107),
    onInProgress: _white,
    highlight: Color(0xFFFFECB3),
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

  /// Side and rating colours carry white text at 7:1 or more.
  static const highContrast = StatColors(
    us: Color(0xFF1B5E20),
    them: Color(0xFFA30000),
    neutral: Color(0xFF37474F),
    attack: Color(0xFF283593),
    ratings: [Color(0xFFA30000), Color(0xFF8F3A00), Color(0xFF3D5A00), Color(0xFF1B5E20)],
    inProgress: _signalYellow,
    onInProgress: _black,
    highlight: _signalYellow,
    court: _white,
    frontZone: Color(0xFFE6E6E6),
    courtLine: _black,
    net: _black,
    discBorder: _black,
    discLabel: _black,
    discNumber: _black,
    serverRing: _black,
    nameplate: _white,
    nameplateBorder: _black,
  );

  final Color us;
  final Color them;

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
  StatColors lerp(StatColors? other, double t) => t < 0.5 || other == null ? this : other;
}

Color sideColor(BuildContext context, Side? side) => StatColors.of(context).side(side);

Color ratingColor(BuildContext context, int rating) => StatColors.of(context).rating(rating);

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
  static const soft = PlayerRolePalette([
    Color(0xFFD7E3FC),
    Color(0xFFB2DFDB),
    Color(0xFFE1BEE7),
    Color(0xFFFFCC80),
    Color(0xFFC5E1A5),
    Color(0xFFCFD8DC),
  ]);
  static const highContrast = PlayerRolePalette([
    _black,
    Color(0xFF283593),
    Color(0xFFA30000),
    Color(0xFF8F3A00),
    Color(0xFF1B5E20),
    _signalYellow,
  ]);

  final List<Color> colors;

  Color color(PlayerRole role) => colors[role.index];

  @override
  PlayerRolePalette copyWith({List<Color>? colors}) => PlayerRolePalette(colors ?? this.colors);

  @override
  PlayerRolePalette lerp(PlayerRolePalette? other, double t) {
    if (other == null) return this;
    return PlayerRolePalette([
      for (var i = 0; i < colors.length; i++) Color.lerp(colors[i], other.colors[i], t)!,
    ]);
  }
}

const _softScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF9E9E9E),
  onPrimary: Color(0xFF000000),
  primaryContainer: Color(0xFFEEEEEE),
  onPrimaryContainer: Color(0xFF767676),
  primaryFixed: Color(0xFFEEEEEE),
  primaryFixedDim: Color(0xFFDADADA),
  onPrimaryFixed: Color(0xFF626262),
  onPrimaryFixedVariant: Color(0xFF8A8A8A),
  secondary: Color(0xFFB8C6EA),
  onSecondary: Color(0xFF000000),
  secondaryContainer: Color(0xFFFFFFFF),
  onSecondaryContainer: Color(0xFF909EC2),
  secondaryFixed: Color(0xFFFFFFFF),
  secondaryFixedDim: Color(0xFFF4FFFF),
  onSecondaryFixed: Color(0xFF7C8AAE),
  onSecondaryFixedVariant: Color(0xFFA4B2D6),
  tertiary: Color(0xFF78D2D9),
  onTertiary: Color(0xFF000000),
  tertiaryContainer: Color(0xFFC8FFFF),
  onTertiaryContainer: Color(0xFF50AAB1),
  tertiaryFixed: Color(0xFFC8FFFF),
  tertiaryFixedDim: Color(0xFFB4FFFF),
  onTertiaryFixed: Color(0xFF3C969D),
  onTertiaryFixedVariant: Color(0xFF64BEC5),
  error: Color(0xFFBA1A1A),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFDAD6),
  onErrorContainer: Color(0xFF93000A),
  surface: Color(0xFFFFFBFE),
  onSurface: Color(0xFF1C1B1F),
  onSurfaceVariant: Color(0xFF49454F),
  surfaceDim: Color(0xFFE6E0E9),
  surfaceBright: Color(0xFFFFFBFE),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFF7F2FA),
  surfaceContainer: Color(0xFFF3EDF7),
  surfaceContainerHigh: Color(0xFFECE6F0),
  surfaceContainerHighest: Color(0xFFE6E0E9),
  outline: Color(0xFF79747E),
  outlineVariant: Color(0xFFCAC4D0),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
  inverseSurface: Color(0xFF313033),
  onInverseSurface: Color(0xFFF4EFF4),
  inversePrimary: Color(0xFF8A8A8A),
  surfaceTint: Color(0xFF9E9E9E),
);

ThemeData buildTheme([AppThemeKind kind = AppThemeKind.classic]) =>
    switch (kind) {
      AppThemeKind.classic => _classicTheme(),
      AppThemeKind.soft => _softTheme(),
      AppThemeKind.highContrast => _highContrastTheme(),
    };

/// Black on white, black chrome, signal yellow for selection; outlines replace tone.
ThemeData _highContrastTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: brandBlue, contrastLevel: 1).copyWith(
    primary: _black,
    onPrimary: _white,
    primaryContainer: _signalYellow,
    onPrimaryContainer: _black,
    secondary: _signalYellow,
    onSecondary: _black,
    secondaryContainer: _signalYellow,
    onSecondaryContainer: _black,
    tertiary: _black,
    onTertiary: _white,
    error: const Color(0xFFA30000),
    onError: _white,
    surface: _white,
    onSurface: _black,
    onSurfaceVariant: _black,
    surfaceContainerLowest: _white,
    surfaceContainerLow: _white,
    surfaceContainer: _white,
    surfaceContainerHigh: _white,
    surfaceContainerHighest: const Color(0xFFEBEBEB),
    outline: _black,
    outlineVariant: _black,
    surfaceTint: Colors.transparent,
  );
  const edge = BorderSide(color: _black, width: 1.5);
  bool selected(Set<WidgetState> s) => s.contains(WidgetState.selected);
  OutlineInputBorder field(double width) => OutlineInputBorder(
        borderSide: BorderSide(color: _black, width: width),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: _white,
    extensions: const [StatColors.highContrast, PlayerRolePalette.highContrast],
    appBarTheme: const AppBarTheme(
      backgroundColor: _black,
      foregroundColor: _white,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: _black,
      indicatorColor: _signalYellow,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: selected(s) ? _black : _white),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: selected(s) ? FontWeight.w700 : FontWeight.w500,
          color: selected(s) ? _signalYellow : _white,
        ),
      ),
    ),
    cardTheme: const CardThemeData(
      color: _white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        side: edge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(side: const BorderSide(color: _black, width: 2)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: field(1.5),
      enabledBorder: field(1.5),
      focusedBorder: field(3),
    ),
    chipTheme: const ChipThemeData(
      side: edge,
      selectedColor: _signalYellow,
      checkmarkColor: _black,
    ),
    listTileTheme: const ListTileThemeData(
      selectedColor: _black,
      selectedTileColor: _signalYellow,
    ),
    dividerTheme: const DividerThemeData(color: _black, thickness: 1),
    dataTableTheme: const DataTableThemeData(
      headingTextStyle: TextStyle(fontWeight: FontWeight.w700, color: _black),
      dividerThickness: 1,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: _white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(28)),
        side: BorderSide(color: _black, width: 2),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: _white,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: _black,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: _signalYellow,
      foregroundColor: _black,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: _black, width: 2),
      ),
    ),
  );
}

ThemeData _softTheme() {
  const scheme = _softScheme;
  bool selected(Set<WidgetState> s) => s.contains(WidgetState.selected);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    extensions: const [PlayerRolePalette.soft],
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surfaceContainer,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.secondary,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
            color: selected(s) ? scheme.onSecondary : scheme.onSurfaceVariant),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: selected(s) ? FontWeight.w600 : FontWeight.normal,
          color: selected(s) ? scheme.onSurface : scheme.onSurfaceVariant,
        ),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.tertiary,
      foregroundColor: scheme.onTertiary,
    ),
  );
}

ThemeData _classicTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: brandBlue).copyWith(
    primary: brandBlue,
    secondary: brandGold,
    onSecondary: brandNavy,
  );
  bool selected(Set<WidgetState> s) => s.contains(WidgetState.selected);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    extensions: const [PlayerRolePalette.classic],
    appBarTheme: const AppBarTheme(
      backgroundColor: brandNavy,
      foregroundColor: Colors.white,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: brandNavy,
      indicatorColor: brandGold,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: selected(s) ? brandNavy : Colors.white70),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: selected(s) ? FontWeight.w600 : FontWeight.normal,
          color: selected(s) ? brandGold : Colors.white70,
        ),
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: brandGold,
      foregroundColor: brandNavy,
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
