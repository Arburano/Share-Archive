import 'package:flutter/widgets.dart';

/// Design tokens of Share Archive. Source of truth: docs/design.md.
///
/// The palette is strictly monochrome: black canvas, dark-grey surfaces,
/// grey text. Colour is reserved for errors only.
abstract final class AppColors {
  /// Canvas. Pure black — the screen behind everything.
  static const black = Color(0xFF000000);

  /// Raised surfaces: sheets, dialogs, the bottom bar.
  static const coal = Color(0xFF141414);

  /// Controls on a surface: inputs, chips, pressed rows.
  static const graphite = Color(0xFF1F1F1F);

  /// Hairlines between rows and around inputs.
  static const line = Color(0xFF2B2B2B);

  /// Tertiary text, idle icons, timestamps.
  static const ash = Color(0xFF6F6F6F);

  /// Secondary text: previews, meta, descriptions.
  static const smoke = Color(0xFFA6A6A6);

  /// Primary text.
  static const paper = Color(0xFFEDEDED);

  /// Primary action fill and the single brightest thing on screen.
  static const white = Color(0xFFFFFFFF);

  /// Errors and destructive actions only.
  static const danger = Color(0xFFFF6B6B);

  /// Search match highlight background.
  static const highlight = Color(0xFF3A3A3A);
}

/// 4-pt spacing grid.
abstract final class AppSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
  static const huge = 48.0;

  /// Horizontal page gutter.
  static const gutter = 20.0;
}

/// Corner radii by hierarchy: the larger the container, the larger the radius.
abstract final class AppRadius {
  static const control = 12.0;
  static const sheet = 24.0;
  static const pill = 999.0;
}

/// Motion durations and curves. Disabled when the OS asks for reduced motion.
abstract final class AppMotion {
  static const fast = Duration(milliseconds: 140);
  static const base = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 420);
  static const curve = Curves.easeOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Type scale on Onest (variable). Ratio ~1.25, sentence case everywhere.
abstract final class AppType {
  static const family = 'Onest';

  static TextStyle _s(
    double size,
    double height,
    FontWeight weight, {
    double letterSpacing = 0,
    Color color = AppColors.paper,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    height: height / size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    letterSpacing: letterSpacing,
    color: color,
  );

  /// Day names in the feed ("Today", "Yesterday", "Thursday").
  static final day = _s(34, 38, FontWeight.w600, letterSpacing: -1.0);

  /// Screen titles.
  static final screen = _s(28, 34, FontWeight.w600, letterSpacing: -0.6);

  /// Item title on the item page.
  static final headline = _s(24, 30, FontWeight.w600, letterSpacing: -0.4);

  /// Row titles.
  static final title = _s(16, 22, FontWeight.w600, letterSpacing: -0.1);

  /// Reading text.
  static final body = _s(16, 25, FontWeight.w400);

  /// Feed previews.
  static final preview = _s(15, 21, FontWeight.w400, color: AppColors.smoke);

  /// Buttons, tabs, chips.
  static final label = _s(15, 20, FontWeight.w500);

  /// Times, hosts, counts.
  static final meta = _s(13, 18, FontWeight.w500, color: AppColors.ash);
}
