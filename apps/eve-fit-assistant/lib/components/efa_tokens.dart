import "package:flutter/material.dart";

/// Semantic design tokens for the multipurpose EFA console surfaces.
///
/// Dark values follow the Workload Console reference palette; light values
/// preserve the same cyan-blue accent identity with WCAG AA text contrast on
/// every surface. Resolve tokens with [EfaTokens.of] so layout values follow
/// the available width rather than the device type.
@immutable
class EfaTokens {
  /// Creates the dark Console token set.
  const EfaTokens.dark({this.wide = false})
    : brightness = Brightness.dark,
      canvas = const Color(0xFF10151B),
      navigation = const Color(0xFF131A22),
      panel = const Color(0xFF171E26),
      icon = const Color(0xFF233346),
      selected = const Color(0xFF22354A),
      hover = const Color(0xFF283D53),
      border = const Color(0xFF2A3541),
      control = const Color(0xFF34404D),
      primaryText = const Color(0xFFE6EEF7),
      secondaryText = const Color(0xFF9CABBC),
      navigationText = const Color(0xFFBAC8D7),
      accent = const Color(0xFF9FCAFC),
      positive = const Color(0xFF7EDABB);

  /// Creates the accessible light fallback token set.
  const EfaTokens.light({this.wide = false})
    : brightness = Brightness.light,
      canvas = const Color(0xFFF4F7FB),
      navigation = const Color(0xFFEBEFF6),
      panel = const Color(0xFFFFFFFF),
      icon = const Color(0xFFE1EDFB),
      selected = const Color(0xFFD5E6FA),
      hover = const Color(0xFFDCE8F6),
      border = const Color(0xFFD0D8E3),
      control = const Color(0xFF68788C),
      primaryText = const Color(0xFF141C26),
      secondaryText = const Color(0xFF46536A),
      navigationText = const Color(0xFF2B3A50),
      accent = const Color(0xFF2B5B8C),
      positive = const Color(0xFF1B5E20);

  /// Resolves tokens for the active [Theme] and [MediaQuery] width.
  ///
  /// Layout switches to the wide set at 900 logical pixels unless [wide] is
  /// explicitly provided.
  factory EfaTokens.of(BuildContext context, {bool? wide}) {
    final resolvedWide = wide ?? MediaQuery.sizeOf(context).width >= _wideBreakpoint;
    return Theme.of(context).brightness == Brightness.dark
        ? EfaTokens.dark(wide: resolvedWide)
        : EfaTokens.light(wide: resolvedWide);
  }

  static const double _wideBreakpoint = 900;

  /// Fraction of available width used by Console content on wide layouts.
  static const double contentWidthFactor = .9;

  /// Default maximum width of Console content on wide layouts.
  static const double contentMaxWidth = 1100;

  // Wide composition defaults. The available panel space determines whether
  // perspective labels and their content can coexist.
  static const double identityIconSize = 56;
  static const double explorerScopeWidth = 264;
  static const double overviewFraction = .32;
  static const double perspectiveRailWidth = 146;

  /// Corner radius of tool and data panels (`radius.panel`).
  static const double panelRadius = 9;

  /// Corner radius of buttons, inputs, and other controls (`radius.control`).
  static const double controlRadius = 6;

  /// Corner radius of icon wells and search fields (`radius.icon`).
  static const double iconRadius = 7;

  /// Icon size for workspace tool entries (`icon.tool`).
  static const double toolIconSize = 22;

  /// Whether the wide layout values apply.
  final bool wide;

  /// Brightness of the palette this token set represents.
  final Brightness brightness;

  /// Page background (`surface.canvas`).
  final Color canvas;

  /// Navigation rail and bottom bar background (`surface.navigation`).
  final Color navigation;

  /// Tool group and data panel background (`surface.panel`).
  final Color panel;

  /// Icon well background (`surface.icon`).
  final Color icon;

  /// Selected row or destination background (`surface.selected`).
  final Color selected;

  /// Hovered row or control background (`surface.hover`).
  final Color hover;

  /// Subtle decorative outline and row separator (`border.subtle`).
  final Color border;

  /// Interactive control boundary (`border.control`).
  final Color control;

  /// Primary titles, row labels, and values (`text.primary`).
  final Color primaryText;

  /// Supporting descriptions, units, and timestamps (`text.secondary`).
  final Color secondaryText;

  /// Navigation item labels (`text.navigation`).
  final Color navigationText;

  /// Group labels, selected labels, and primary actions (`accent.primary`).
  final Color accent;

  /// Favorable result foreground; pair with a sign or label (`text.positive`).
  final Color positive;

  /// Supply the same palette to Material widgets, including pushed routes and dialogs.
  ColorScheme colorScheme(Color seed) => ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: seed,
    surface: canvas,
    surfaceContainerLow: navigation,
    surfaceContainer: panel,
    onSurface: primaryText,
    onSurfaceVariant: secondaryText,
    primary: accent,
    primaryContainer: selected,
    onPrimaryContainer: primaryText,
    outlineVariant: border,
  );

  // Console typography and dimensions are for wide layouts. Compact surfaces
  // inherit Material 3 defaults from the global theme instead.
  /// Wide page title (`type.page`).
  TextStyle get pageTitle => TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.25,
    letterSpacing: -0.5,
    color: primaryText,
  );

  /// Subsection title (`type.section`): 17, bold.
  TextStyle get sectionTitle =>
      TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: primaryText);

  /// Uppercase tool-group label (`type.group`): 11, semibold, monospace where
  /// supported, 1.6 line height and 1.3 Latin tracking, accent colored.
  TextStyle get groupLabel => TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.6,
    letterSpacing: 1.3,
    fontFamily: "monospace",
    fontFamilyFallback: const ["Menlo", "Consolas", "Courier New"],
    color: accent,
  );

  /// Tool or object name (`type.row`): 14, semibold.
  TextStyle get rowTitle =>
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: primaryText);

  /// Controls, data rows, and body copy (`type.body`): 14, regular, 1.5 line height.
  TextStyle get body =>
      TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.5, color: primaryText);

  /// Descriptions, units, and timestamps (`type.support`).
  TextStyle get support =>
      TextStyle(fontSize: 13, fontWeight: FontWeight.w400, color: secondaryText);

  /// Key figures with visible units (`type.metric`).
  TextStyle get metric => TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: primaryText,
  );

  EdgeInsets get panelPadding => const EdgeInsets.symmetric(vertical: 18, horizontal: 20);
  EdgeInsets get rowPadding => const EdgeInsets.symmetric(vertical: 14);
  double get panelGap => 16;
  double get rowMinHeight => 60;
  double get iconWell => 39;
  double get topInset => 36;
  double get sectionGap => 30;
}
