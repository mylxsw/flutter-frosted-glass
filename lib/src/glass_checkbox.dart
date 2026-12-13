import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// A frosted-glass checkbox supporting checked, unchecked, and indeterminate
/// tristate values with animated stroke drawing and snappy spring pop.
class GlassCheckbox extends StatefulWidget {
  const GlassCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.tristate = false,
    this.label,
    this.enabled = true,
    this.accentColor,
    this.semanticLabel,
    this.useBackdropGroup = false,
  }) : assert(tristate || value != null);

  final bool? value;
  final ValueChanged<bool?>? onChanged;
  final bool tristate;
  final String? label;
  final bool enabled;
  final Color? accentColor;
  final String? semanticLabel;
  final bool useBackdropGroup;

  @override
  State<GlassCheckbox> createState() => _GlassCheckboxState();
}

class _GlassCheckboxState extends State<GlassCheckbox>
    with TickerProviderStateMixin {
  static const double _boxSize = 24;
  static const BorderRadius _boxRadius = BorderRadius.all(Radius.circular(7));

  late final AnimationController _checkController;
  late final AnimationController _popController;
  bool _focused = false;
  bool _hovered = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;
  bool get _isMarked => widget.value != false;

  @override
  void initState() {
    super.initState();
    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      value: _isMarked ? 1.0 : 0.0,
    );
    _popController = AnimationController(
      vsync: this,
      value: 1.0,
      lowerBound: 0.75,
      upperBound: 1.15,
    );
  }

  @override
  void didUpdateWidget(GlassCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      final reduced = GlassMotion.shouldReduceMotion(context);
      if (_isMarked) {
        _checkController.animateTo(
          1.0,
          duration: reduced
              ? GlassMotion.reducedDuration
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
        );
      } else {
        _checkController.animateTo(
          0.0,
          duration: reduced
              ? GlassMotion.reducedDuration
              : const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
      if (!reduced) {
        _popController.value = 0.88;
        GlassMotion.animateSpring(
          _popController,
          target: 1.0,
          spring: GlassMotion.snappy,
          reducedMotion: false,
          velocity: 3.5,
        );
      }
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _checkController.dispose();
    _popController.dispose();
    super.dispose();
  }

  final _focus = FocusNode(debugLabel: 'GlassCheckbox');

  void _handleTap() {
    if (!_isInteractive) {
      return;
    }
    _focus.requestFocus();
    if (GlassTheme.isTouchPlatform(context)) {
      HapticFeedback.selectionClick();
    }
    final bool? next;
    if (!widget.tristate) {
      next = !(widget.value ?? false);
    } else {
      next = switch (widget.value) {
        false => true,
        true => null,
        null => false,
      };
    }
    widget.onChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final accent = widget.accentColor ?? theme.accent;
    final minExtent = GlassTheme.minHitExtent(context);

    final box = AnimatedBuilder(
      animation: Listenable.merge([_checkController, _popController]),
      builder: (context, _) {
        final tint = _isMarked
            ? accent.withValues(alpha: _isInteractive ? 0.92 : 0.44)
            : (_isInteractive
                  ? (theme.isDark
                        ? const Color(0x1EFFFFFF)
                        : const Color(0x14000000))
                  : (theme.isDark
                        ? const Color(0x0DFFFFFF)
                        : const Color(0x0A000000)));

        final borderColor = _isMarked
            ? Color.lerp(accent, Colors.white, _hovered ? 0.35 : 0.18)!
            : (_hovered && _isInteractive
                  ? theme.accent
                  : (theme.isDark
                        ? const Color(0x33FFFFFF)
                        : const Color(0x24000000)));

        final surface = GlassSurface(
          lensDepth: _isMarked ? 1.3 : .85,
          tier: _isMarked
              ? GlassMaterialTier.tinted
              : GlassMaterialTier.regular,
          blurSigma: 10,
          tint: tint,
          borderColor: borderColor,
          borderRadius: _boxRadius,
          useBackdropGroup: widget.useBackdropGroup,
          showShadow: _hovered && _isInteractive,
          child: SizedBox(
            width: _boxSize,
            height: _boxSize,
            child: CustomPaint(
              painter: _CheckboxGlyphPainter(
                progress: _checkController.value,
                indeterminate: widget.tristate && widget.value == null,
                color: !_isInteractive
                    ? theme.disabledInk
                    : !theme.highContrast && LiquidLens.available(context)
                    ? theme.primaryInk
                    : theme.onAccent,
              ),
            ),
          ),
        );

        if (theme.reducedMotion) {
          return surface;
        }
        return Transform.scale(scale: _popController.value, child: surface);
      },
    );

    final interactiveBox = GlassInteractiveWrapper(
      focusNode: _focus,
      enabled: _isInteractive,
      focused: _focused,
      borderRadius: _boxRadius,
      minHitWidth: minExtent,
      minHitHeight: minExtent,
      onFocusChange: (focused) {
        if (_focused != focused) {
          setState(() => _focused = focused);
        }
      },
      onHoverChange: (hovered) {
        if (_hovered != hovered) {
          setState(() => _hovered = hovered);
        }
      },
      onPointerMove: (_) {},
      onActivate: _handleTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _isInteractive ? _handleTap : null,
        child: SizedBox(
          width: minExtent,
          height: minExtent,
          child: Center(child: box),
        ),
      ),
    );

    return Semantics(
      checked: widget.value == true,
      mixed: widget.tristate && widget.value == null,
      enabled: _isInteractive,
      label: widget.semanticLabel ?? widget.label,
      child: widget.label == null
          ? interactiveBox
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _isInteractive ? _handleTap : null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  interactiveBox,
                  const SizedBox(width: GlassSpacing.xs),
                  Flexible(
                    child: Text(
                      widget.label!,
                      style: TextStyle(
                        color: _isInteractive
                            ? theme.primaryInk
                            : theme.disabledInk,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _CheckboxGlyphPainter extends CustomPainter {
  const _CheckboxGlyphPainter({
    required this.progress,
    required this.indeterminate,
    required this.color,
  });

  final double progress;
  final bool indeterminate;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.01) {
      return;
    }

    final paint = Paint()
      ..color = color.withValues(alpha: (color.a * progress).clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (indeterminate) {
      final y = size.height * 0.5;
      final startX = size.width * 0.27;
      final endX = startX + (size.width * 0.46) * progress;
      canvas.drawLine(Offset(startX, y), Offset(endX, y), paint);
      return;
    }

    final p1 = Offset(size.width * 0.25, size.height * 0.52);
    final p2 = Offset(size.width * 0.43, size.height * 0.70);
    final p3 = Offset(size.width * 0.76, size.height * 0.32);

    final path = Path()..moveTo(p1.dx, p1.dy);
    if (progress < 0.45) {
      final t = progress / 0.45;
      path.lineTo(
        p1.dx + (p2.dx - p1.dx) * t,
        p1.dy + (p2.dy - p1.dy) * t,
      );
    } else {
      final t = (progress - 0.45) / 0.55;
      path.lineTo(p2.dx, p2.dy);
      path.lineTo(
        p2.dx + (p3.dx - p2.dx) * t,
        p2.dy + (p3.dy - p2.dy) * t,
      );
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CheckboxGlyphPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.indeterminate != indeterminate ||
        oldDelegate.color != color;
  }
}
