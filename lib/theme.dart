import 'package:material_ui/material_ui.dart';

/// A skin is a set of color tokens. Screens read colors only through
/// [KcSkin.of] or the ThemeData built from it, so adding Bright, Dark or
/// Neon Proof later means adding one more KcSkin, not touching screens.
@immutable
class KcSkin extends ThemeExtension<KcSkin> {
  const KcSkin({
    required this.name,
    required this.parchment,
    required this.parchmentDeep,
    required this.header,
    required this.headerDeep,
    required this.gold,
    required this.ink,
    required this.inkSoft,
    required this.seal,
    required this.border,
  });

  final String name;

  /// Page and card background.
  final Color parchment;
  final Color parchmentDeep;

  /// App bar and navigation bar.
  final Color header;
  final Color headerDeep;

  /// Header text, borders, highlights.
  final Color gold;

  /// Body text on parchment.
  final Color ink;
  final Color inkSoft;

  /// Score badge (wax seal).
  final Color seal;
  final Color border;

  static KcSkin of(BuildContext context) =>
      Theme.of(context).extension<KcSkin>() ?? mutedAmber;

  @override
  KcSkin copyWith() => this;

  @override
  KcSkin lerp(KcSkin? other, double t) => t < 0.5 ? this : (other ?? this);
}

/// Muted Amber, no mascot (Duane, 2026-12-04): aged parchment, burgundy
/// leather, brass gold, wax-seal badges.
const KcSkin mutedAmber = KcSkin(
  name: 'Muted Amber',
  parchment: Color(0xFFF1E4C6),
  parchmentDeep: Color(0xFFE3CFA4),
  header: Color(0xFF5A1F24),
  headerDeep: Color(0xFF3E1418),
  gold: Color(0xFFD9B26A),
  ink: Color(0xFF3A2414),
  inkSoft: Color(0xFF6B4B32),
  seal: Color(0xFF8E1F24),
  border: Color(0xFFB08A4E),
);

const KcSkin activeSkin = mutedAmber;

const _serif = 'Cinzel';

ThemeData buildTheme([KcSkin skin = activeSkin]) {
  final scheme = ColorScheme.fromSeed(
    seedColor: skin.header,
    primary: skin.header,
    onPrimary: skin.gold,
    secondary: skin.gold,
    onSecondary: skin.headerDeep,
    tertiary: skin.seal,
    surface: skin.parchment,
    onSurface: skin.ink,
  );
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: skin.border),
  );
  return ThemeData(
    colorScheme: scheme,
    extensions: [skin],
    scaffoldBackgroundColor: skin.parchment,
    appBarTheme: AppBarTheme(
      backgroundColor: skin.header,
      foregroundColor: skin.gold,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: _serif,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
        color: skin.gold,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: skin.headerDeep,
      indicatorColor: skin.header,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? skin.gold
              : skin.gold.withValues(alpha: 0.6),
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 11,
          letterSpacing: 0.8,
          color: s.contains(WidgetState.selected)
              ? skin.gold
              : skin.gold.withValues(alpha: 0.6),
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: Color.lerp(skin.parchment, Colors.white, 0.35),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: skin.border, width: 1.2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: skin.header,
        foregroundColor: skin.gold,
        textStyle: const TextStyle(
          fontFamily: _serif,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: skin.gold),
        ),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? skin.header : null,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? skin.gold : skin.ink,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: skin.border)),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: skin.parchment,
      selectedColor: skin.parchmentDeep,
      side: BorderSide(color: skin.border),
      labelStyle: TextStyle(color: skin.ink),
      checkmarkColor: skin.header,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: skin.gold,
      unselectedLabelColor: skin.gold.withValues(alpha: 0.6),
      indicatorColor: skin.gold,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: skin.border,
      thumbColor: skin.header,
      inactiveTrackColor: skin.parchmentDeep,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: outline,
      enabledBorder: outline,
      filled: true,
      fillColor: Color.lerp(skin.parchment, Colors.white, 0.5),
    ),
    textTheme: TextTheme(
      headlineMedium: TextStyle(
        fontFamily: _serif,
        fontWeight: FontWeight.w700,
        color: skin.ink,
      ),
      titleLarge: TextStyle(
        fontFamily: _serif,
        fontWeight: FontWeight.w700,
        color: skin.ink,
      ),
      titleMedium: TextStyle(
        fontFamily: _serif,
        fontWeight: FontWeight.w600,
        color: skin.ink,
      ),
    ),
  );
}
