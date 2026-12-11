import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Material elevation and translucency presets for frosted glass containers.
enum GlassMaterialTier {
  /// Low-emphasis nested chips, tracks, badges, and secondary pills.
  subtle,

  /// Default surface for cards, buttons, inputs, and segmented tab tracks.
  regular,

  /// High-legibility overlays such as dialogs, sheets, menus, and toasts.
  prominent,

  /// Accent-tinted glass used for primary CTAs and active selection lenses.
  tinted,
}

/// Standard height sizes for interactive glass controls.
enum GlassControlSize {
  /// Compact 36px visual height.
  sm,

  /// Default 44px visual height.
  md,

  /// Large 52px visual height.
  lg,
}

/// Semantic color tones shared by badges, toasts, and feedback states.
enum GlassTone {
  neutral,
  accent,
  success,
  warning,
  danger,
  info,
}

/// Corner radius scale for frosted glass components.
abstract final class GlassRadii {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 28;
  static const double pill = 999;

  static const BorderRadius xsRadius = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius smRadius = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdRadius = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgRadius = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlRadius = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillRadius = BorderRadius.all(
    Radius.circular(pill),
  );
}

/// 4pt spacing grid tokens.
abstract final class GlassSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

/// Resolved visual specification for a single [GlassMaterialTier].
@immutable
class GlassTierSpec {
  const GlassTierSpec({
    required this.blurSigma,
    required this.fillColor,
    required this.borderColor,
    required this.specularColor,
  });

  final double blurSigma;
  final Color fillColor;
  final Color borderColor;
  final Color specularColor;

  GlassTierSpec copyWith({
    double? blurSigma,
    Color? fillColor,
    Color? borderColor,
    Color? specularColor,
  }) {
    return GlassTierSpec(
      blurSigma: blurSigma ?? this.blurSigma,
      fillColor: fillColor ?? this.fillColor,
      borderColor: borderColor ?? this.borderColor,
      specularColor: specularColor ?? this.specularColor,
    );
  }

  static GlassTierSpec lerp(GlassTierSpec a, GlassTierSpec b, double t) {
    return GlassTierSpec(
      blurSigma: ui.lerpDouble(a.blurSigma, b.blurSigma, t) ?? b.blurSigma,
      fillColor: Color.lerp(a.fillColor, b.fillColor, t) ?? b.fillColor,
      borderColor: Color.lerp(a.borderColor, b.borderColor, t) ?? b.borderColor,
      specularColor:
          Color.lerp(a.specularColor, b.specularColor, t) ?? b.specularColor,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is GlassTierSpec &&
            other.blurSigma == blurSigma &&
            other.fillColor == fillColor &&
            other.borderColor == borderColor &&
            other.specularColor == specularColor);
  }

  @override
  int get hashCode =>
      Object.hash(blurSigma, fillColor, borderColor, specularColor);
}

/// Theme extension defining the Frosted Glass visual tokens aligned with the
/// neutral editorial surface & optical glass specification.
@immutable
class GlassThemeData extends ThemeExtension<GlassThemeData> {
  const GlassThemeData({
    required this.brightness,
    required this.primaryInk,
    required this.secondaryInk,
    required this.disabledInk,
    required this.accent,
    required this.accentHover,
    required this.accentPressed,
    required this.onAccent,
    required this.warmAccent,
    required this.warmHighlight,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.focusRingColor,
    required this.shadowColor,
    required this.shadowBlurRadius,
    required this.shadowOffset,
    required this.subtle,
    required this.regular,
    required this.prominent,
    required this.tinted,
    this.reducedMotion = false,
    this.highContrast = false,
  });

  /// Light mode neutral optical glass tokens (`#FBFBFC` / `#ECECEE` / `#0B0B0C`, `#3291FF` semantic accent).
  factory GlassThemeData.light({
    bool reducedMotion = false,
    bool highContrast = false,
  }) {
    return GlassThemeData(
      brightness: Brightness.light,
      primaryInk: const Color(0xFF0B0B0C),
      secondaryInk: const Color(0xFF66666E),
      disabledInk: const Color(0x736E6E75),
      accent: const Color(0xFF3291FF),
      accentHover: const Color(0xFF2788F5),
      accentPressed: const Color(0xFF1A73E8),
      onAccent: const Color(0xFFFFFFFF),
      warmAccent: const Color(0xFFF25C19),
      warmHighlight: const Color(0xFFFF9500),
      success: const Color(0xFF059669),
      warning: const Color(0xFF954F00),
      danger: const Color(0xFFE11D48),
      info: const Color(0xFF1B5BCC),
      focusRingColor: const Color(0xFF2788F5),
      shadowColor: const Color(0x18000000),
      shadowBlurRadius: 20,
      shadowOffset: const Offset(0, 8),
      subtle: const GlassTierSpec(
        blurSigma: 10,
        fillColor: Color(0x73FFFFFF),
        borderColor: Color(0x14000000),
        specularColor: Color(0xCCFFFFFF),
      ),
      regular: const GlassTierSpec(
        blurSigma: 16,
        fillColor: Color(0xA6FFFFFF),
        borderColor: Color(0x14000000),
        specularColor: Color(0xEBFFFFFF),
      ),
      prominent: const GlassTierSpec(
        blurSigma: 24,
        fillColor: Color(0xDBFFFFFF),
        borderColor: Color(0x1C000000),
        specularColor: Color(0xF5FFFFFF),
      ),
      tinted: const GlassTierSpec(
        blurSigma: 14,
        fillColor: Color(0xDE3291FF),
        borderColor: Color(0x66FFFFFF),
        specularColor: Color(0xD9FFFFFF),
      ),
      reducedMotion: reducedMotion,
      highContrast: highContrast,
    );
  }

  /// Dark mode neutral optical glass tokens (`#08090A` / `#121315` / `#F4F4F5`, `#3291FF` semantic accent).
  factory GlassThemeData.dark({
    bool reducedMotion = false,
    bool highContrast = false,
  }) {
    return GlassThemeData(
      brightness: Brightness.dark,
      primaryInk: const Color(0xFFF4F4F5),
      secondaryInk: const Color(0xFF8E8F98),
      disabledInk: const Color(0x737C7D85),
      accent: const Color(0xFF3291FF),
      accentHover: const Color(0xFF4BA0FF),
      accentPressed: const Color(0xFF1E7AE6),
      onAccent: const Color(0xFFFFFFFF),
      warmAccent: const Color(0xFFF25C19),
      warmHighlight: const Color(0xFFFF9500),
      success: const Color(0xFF30D158),
      warning: const Color(0xFFF2C27B),
      danger: const Color(0xFFF43F5E),
      info: const Color(0xFF7CB0FF),
      focusRingColor: const Color(0xFF3291FF),
      shadowColor: const Color(0x52000000),
      shadowBlurRadius: 24,
      shadowOffset: const Offset(0, 10),
      subtle: const GlassTierSpec(
        blurSigma: 10,
        fillColor: Color(0x14FFFFFF),
        borderColor: Color(0x13FFFFFF),
        specularColor: Color(0x38FFFFFF),
      ),
      regular: const GlassTierSpec(
        blurSigma: 16,
        fillColor: Color(0x1FFFFFFF),
        borderColor: Color(0x13FFFFFF),
        specularColor: Color(0x52FFFFFF),
      ),
      prominent: const GlassTierSpec(
        blurSigma: 24,
        fillColor: Color(0xD9121315),
        borderColor: Color(0x1FFFFFFF),
        specularColor: Color(0x66FFFFFF),
      ),
      tinted: const GlassTierSpec(
        blurSigma: 14,
        fillColor: Color(0xD93291FF),
        borderColor: Color(0x59FFFFFF),
        specularColor: Color(0xB8FFFFFF),
      ),
      reducedMotion: reducedMotion,
      highContrast: highContrast,
    );
  }

  final Brightness brightness;
  final Color primaryInk;
  final Color secondaryInk;
  final Color disabledInk;
  final Color accent;
  final Color accentHover;
  final Color accentPressed;
  final Color onAccent;
  final Color warmAccent;
  final Color warmHighlight;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color focusRingColor;
  final Color shadowColor;
  final double shadowBlurRadius;
  final Offset shadowOffset;
  final GlassTierSpec subtle;
  final GlassTierSpec regular;
  final GlassTierSpec prominent;
  final GlassTierSpec tinted;
  final bool reducedMotion;
  final bool highContrast;

  bool get isDark => brightness == Brightness.dark;

  /// Resolves the [GlassTierSpec] for [tier], applying high-contrast boosts
  /// when [highContrast] is enabled.
  GlassTierSpec tierSpec(GlassMaterialTier tier) {
    final base = switch (tier) {
      GlassMaterialTier.subtle => subtle,
      GlassMaterialTier.regular => regular,
      GlassMaterialTier.prominent => prominent,
      GlassMaterialTier.tinted => tinted,
    };
    if (!highContrast) {
      return base;
    }
    final boostedAlpha = (base.fillColor.a + 0.22).clamp(0.0, 0.94);
    final hcBorder = isDark
        ? const Color(0xE6FFFFFF)
        : const Color(0xD90B0B0C);
    return base.copyWith(
      fillColor: base.fillColor.withValues(alpha: boostedAlpha),
      borderColor: tier == GlassMaterialTier.tinted
          ? (isDark ? const Color(0xE6FFFFFF) : const Color(0xE60B0B0C))
          : hcBorder,
    );
  }

  /// Resolves the semantic color associated with [tone].
  Color toneColor(GlassTone tone) {
    return switch (tone) {
      GlassTone.neutral => secondaryInk,
      GlassTone.accent => accent,
      GlassTone.success => success,
      GlassTone.warning => warning,
      GlassTone.danger => danger,
      GlassTone.info => info,
    };
  }

  /// Control height in logical pixels for [size].
  static double controlHeight(GlassControlSize size) {
    return switch (size) {
      GlassControlSize.sm => 36,
      GlassControlSize.md => 44,
      GlassControlSize.lg => 52,
    };
  }

  /// Internal hairline divider color suitable for grouped surfaces.
  Color get hairlineColor =>
      isDark ? const Color(0x13FFFFFF) : const Color(0x14000000);

  /// Whether the active platform is touch-first mobile (48dp minimum hit box).
  static bool isTouchPlatform(BuildContext context) {
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.iOS || platform == TargetPlatform.android;
  }

  /// Minimum interactive hit box dimension for the current platform.
  static double minHitExtent(BuildContext context) {
    return isTouchPlatform(context) ? 48 : 36;
  }

  @override
  GlassThemeData copyWith({
    Brightness? brightness,
    Color? primaryInk,
    Color? secondaryInk,
    Color? disabledInk,
    Color? accent,
    Color? accentHover,
    Color? accentPressed,
    Color? onAccent,
    Color? warmAccent,
    Color? warmHighlight,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    Color? focusRingColor,
    Color? shadowColor,
    double? shadowBlurRadius,
    Offset? shadowOffset,
    GlassTierSpec? subtle,
    GlassTierSpec? regular,
    GlassTierSpec? prominent,
    GlassTierSpec? tinted,
    bool? reducedMotion,
    bool? highContrast,
  }) {
    return GlassThemeData(
      brightness: brightness ?? this.brightness,
      primaryInk: primaryInk ?? this.primaryInk,
      secondaryInk: secondaryInk ?? this.secondaryInk,
      disabledInk: disabledInk ?? this.disabledInk,
      accent: accent ?? this.accent,
      accentHover: accentHover ?? this.accentHover,
      accentPressed: accentPressed ?? this.accentPressed,
      onAccent: onAccent ?? this.onAccent,
      warmAccent: warmAccent ?? this.warmAccent,
      warmHighlight: warmHighlight ?? this.warmHighlight,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      focusRingColor: focusRingColor ?? this.focusRingColor,
      shadowColor: shadowColor ?? this.shadowColor,
      shadowBlurRadius: shadowBlurRadius ?? this.shadowBlurRadius,
      shadowOffset: shadowOffset ?? this.shadowOffset,
      subtle: subtle ?? this.subtle,
      regular: regular ?? this.regular,
      prominent: prominent ?? this.prominent,
      tinted: tinted ?? this.tinted,
      reducedMotion: reducedMotion ?? this.reducedMotion,
      highContrast: highContrast ?? this.highContrast,
    );
  }

  @override
  GlassThemeData lerp(ThemeExtension<GlassThemeData>? other, double t) {
    if (other is! GlassThemeData) {
      return this;
    }
    return GlassThemeData(
      brightness: t < 0.5 ? brightness : other.brightness,
      primaryInk: Color.lerp(primaryInk, other.primaryInk, t) ?? primaryInk,
      secondaryInk:
          Color.lerp(secondaryInk, other.secondaryInk, t) ?? secondaryInk,
      disabledInk: Color.lerp(disabledInk, other.disabledInk, t) ?? disabledInk,
      accent: Color.lerp(accent, other.accent, t) ?? accent,
      accentHover: Color.lerp(accentHover, other.accentHover, t) ?? accentHover,
      accentPressed:
          Color.lerp(accentPressed, other.accentPressed, t) ?? accentPressed,
      onAccent: Color.lerp(onAccent, other.onAccent, t) ?? onAccent,
      warmAccent: Color.lerp(warmAccent, other.warmAccent, t) ?? warmAccent,
      warmHighlight:
          Color.lerp(warmHighlight, other.warmHighlight, t) ?? warmHighlight,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      danger: Color.lerp(danger, other.danger, t) ?? danger,
      info: Color.lerp(info, other.info, t) ?? info,
      focusRingColor:
          Color.lerp(focusRingColor, other.focusRingColor, t) ?? focusRingColor,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t) ?? shadowColor,
      shadowBlurRadius:
          ui.lerpDouble(shadowBlurRadius, other.shadowBlurRadius, t) ??
          shadowBlurRadius,
      shadowOffset:
          Offset.lerp(shadowOffset, other.shadowOffset, t) ?? shadowOffset,
      subtle: GlassTierSpec.lerp(subtle, other.subtle, t),
      regular: GlassTierSpec.lerp(regular, other.regular, t),
      prominent: GlassTierSpec.lerp(prominent, other.prominent, t),
      tinted: GlassTierSpec.lerp(tinted, other.tinted, t),
      reducedMotion: t < 0.5 ? reducedMotion : other.reducedMotion,
      highContrast: t < 0.5 ? highContrast : other.highContrast,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is GlassThemeData &&
            other.brightness == brightness &&
            other.primaryInk == primaryInk &&
            other.secondaryInk == secondaryInk &&
            other.disabledInk == disabledInk &&
            other.accent == accent &&
            other.accentHover == accentHover &&
            other.accentPressed == accentPressed &&
            other.onAccent == onAccent &&
            other.warmAccent == warmAccent &&
            other.warmHighlight == warmHighlight &&
            other.success == success &&
            other.warning == warning &&
            other.danger == danger &&
            other.info == info &&
            other.focusRingColor == focusRingColor &&
            other.shadowColor == shadowColor &&
            other.shadowBlurRadius == shadowBlurRadius &&
            other.shadowOffset == shadowOffset &&
            other.subtle == subtle &&
            other.regular == regular &&
            other.prominent == prominent &&
            other.tinted == tinted &&
            other.reducedMotion == reducedMotion &&
            other.highContrast == highContrast);
  }

  @override
  int get hashCode => Object.hashAll([
    brightness,
    primaryInk,
    secondaryInk,
    disabledInk,
    accent,
    accentHover,
    accentPressed,
    onAccent,
    warmAccent,
    warmHighlight,
    success,
    warning,
    danger,
    info,
    focusRingColor,
    shadowColor,
    shadowBlurRadius,
    shadowOffset,
    subtle,
    regular,
    prominent,
    tinted,
    reducedMotion,
    highContrast,
  ]);
}

/// Inherited theme wrapper and lookup helper for [GlassThemeData].
class GlassTheme extends InheritedWidget {
  const GlassTheme({super.key, required this.data, required super.child});

  final GlassThemeData data;

  /// Resolves the active [GlassThemeData] from the nearest [GlassTheme],
  /// [ThemeData.extensions], or automatically from [Theme.of(context).brightness].
  ///
  /// Also adapts automatically to [MediaQuery.disableAnimationsOf] and
  /// [MediaQuery.highContrastOf].
  static GlassThemeData of(BuildContext context) {
    final inherited = context.dependOnInheritedWidgetOfExactType<GlassTheme>();
    final theme = Theme.of(context);
    final ext = theme.extension<GlassThemeData>();
    final base =
        inherited?.data ??
        ext ??
        (theme.brightness == Brightness.dark
            ? GlassThemeData.dark()
            : GlassThemeData.light());

    final mediaReduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final mediaHighContrast = MediaQuery.maybeHighContrastOf(context) ?? false;

    final reduced = base.reducedMotion || mediaReduced;
    final highContrast = base.highContrast || mediaHighContrast;

    if (reduced == base.reducedMotion && highContrast == base.highContrast) {
      return base;
    }
    return base.copyWith(reducedMotion: reduced, highContrast: highContrast);
  }

  /// Control height in logical pixels for [size].
  static double controlHeight(GlassControlSize size) =>
      GlassThemeData.controlHeight(size);

  /// Whether the active platform is touch-first mobile (48dp minimum hit box).
  static bool isTouchPlatform(BuildContext context) =>
      GlassThemeData.isTouchPlatform(context);

  /// Minimum interactive hit box dimension for the current platform.
  static double minHitExtent(BuildContext context) =>
      GlassThemeData.minHitExtent(context);

  @override
  bool updateShouldNotify(GlassTheme oldWidget) => oldWidget.data != data;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<GlassThemeData>('data', data));
  }
}
