import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';

/// Placement side for [GlassSheet].
enum GlassSheetSide { bottom, trailing }

/// A prominent frosted-glass sheet with drag handle, rubber-band overscroll
/// resistance, and swipe/flick dismissal.
class GlassSheet extends StatefulWidget {
  const GlassSheet({
    super.key,
    required this.child,
    this.side = GlassSheetSide.bottom,
    this.title,
    this.showDragHandle = true,
    this.isDismissible = true,
    this.onDismissRequested,
    this.maxWidth = 360,
    this.maxHeight,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 20),
  });

  final Widget child;
  final GlassSheetSide side;
  final Widget? title;
  final bool showDragHandle;
  final bool isDismissible;
  final VoidCallback? onDismissRequested;
  final double maxWidth;
  final double? maxHeight;
  final EdgeInsetsGeometry padding;

  @override
  State<GlassSheet> createState() => _GlassSheetState();
}

class _GlassSheetState extends State<GlassSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dragController;
  double _dragExtent = 0;

  @override
  void initState() {
    super.initState();
    _dragController = AnimationController.unbounded(vsync: this, value: 0);
    _dragController.addListener(() {
      if (mounted) {
        setState(() => _dragExtent = _dragController.value);
      }
    });
  }

  @override
  void dispose() {
    _dragController.dispose();
    super.dispose();
  }

  void _reboundToZero() {
    GlassMotion.animateSpring(
      _dragController,
      target: 0,
      spring: GlassMotion.rubberBand,
      reducedMotion: GlassMotion.shouldReduceMotion(context),
    );
  }

  void _handleDragUpdate(double delta) {
    if (!widget.isDismissible) {
      return;
    }
    _dragController.stop();
    final next = _dragExtent + delta;
    // Resist pulling past open resting position with 0.25x rubber band.
    final resisted = next < 0 ? next * 0.25 : next;
    _dragController.value = resisted;
  }

  void _handleDragEnd(double velocity, double panelExtent) {
    if (!widget.isDismissible) {
      _reboundToZero();
      return;
    }
    final threshold = panelExtent * 0.35;
    if (_dragExtent > threshold || velocity > 600) {
      if (widget.onDismissRequested != null) {
        widget.onDismissRequested!();
        return;
      }
    }
    _reboundToZero();
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final isBottom = widget.side == GlassSheetSide.bottom;
    final radius = isBottom
        ? const BorderRadius.vertical(top: Radius.circular(GlassRadii.xl))
        : const BorderRadius.horizontal(left: Radius.circular(GlassRadii.xl));

    return LayoutBuilder(
      builder: (context, constraints) {
        final panelExtent = isBottom
            ? (widget.maxHeight ?? (constraints.hasBoundedHeight
                  ? constraints.maxHeight
                  : 320.0))
            : widget.maxWidth;

        final handle = widget.showDragHandle
            ? GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragUpdate: isBottom
                    ? (d) => _handleDragUpdate(d.delta.dy)
                    : null,
                onVerticalDragEnd: isBottom
                    ? (d) =>
                          _handleDragEnd(d.velocity.pixelsPerSecond.dy, panelExtent)
                    : null,
                onHorizontalDragUpdate: !isBottom
                    ? (d) => _handleDragUpdate(d.delta.dx)
                    : null,
                onHorizontalDragEnd: !isBottom
                    ? (d) =>
                          _handleDragEnd(d.velocity.pixelsPerSecond.dx, panelExtent)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Center(
                    child: Container(
                      width: isBottom ? 40 : 4,
                      height: isBottom ? 4 : 40,
                      decoration: BoxDecoration(
                        borderRadius: GlassRadii.pillRadius,
                        color: theme.secondaryInk.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                ),
              )
            : const SizedBox.shrink();

        final content = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isBottom && widget.showDragHandle) handle,
            if (widget.title != null) ...[
              DefaultTextStyle.merge(
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                child: widget.title!,
              ),
              const SizedBox(height: GlassSpacing.sm),
            ],
            Flexible(
              child: SingleChildScrollView(child: widget.child),
            ),
          ],
        );

        final panel = ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isBottom ? double.infinity : widget.maxWidth,
            maxHeight: widget.maxHeight ?? double.infinity,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: GlassSurface(
              tier: GlassMaterialTier.prominent,
              borderRadius: radius,
              padding: widget.padding,
              child: isBottom
                  ? content
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.showDragHandle) ...[
                          handle,
                          const SizedBox(width: 12),
                        ],
                        Expanded(child: content),
                      ],
                    ),
            ),
          ),
        );

        final offset = isBottom
            ? Offset(0, _dragExtent)
            : Offset(_dragExtent, 0);

        return Transform.translate(offset: offset, child: panel);
      },
    );
  }
}

/// Shows a [GlassSheet] either from the bottom or trailing edge with a dimmed
/// backdrop scrim and gentle spring entrance.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  GlassSheetSide side = GlassSheetSide.bottom,
  double? initialChildSize,
  bool isDismissible = true,
  Widget? title,
}) {
  final theme = GlassTheme.of(context);
  final reduced = theme.reducedMotion;
  final isBottom = side == GlassSheetSide.bottom;

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: isDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x520B1517),
    transitionDuration: reduced
        ? GlassMotion.reducedDuration
        : const Duration(milliseconds: 280),
    pageBuilder: (sheetContext, animation, secondaryAnimation) {
      final mediaSize = MediaQuery.sizeOf(sheetContext);
      final maxHeight = isBottom && initialChildSize != null
          ? mediaSize.height * initialChildSize.clamp(0.25, 0.92)
          : mediaSize.height * 0.86;

      return SafeArea(
        top: isBottom,
        bottom: false,
        child: Align(
          alignment: isBottom ? Alignment.bottomCenter : Alignment.centerRight,
          child: GlassSheet(
            side: side,
            title: title,
            isDismissible: isDismissible,
            maxHeight: isBottom ? maxHeight : mediaSize.height,
            onDismissRequested: () => Navigator.of(sheetContext).maybePop(),
            child: builder(sheetContext),
          ),
        ),
      );
    },
    transitionBuilder: (sheetContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      if (reduced) {
        return FadeTransition(opacity: curved, child: child);
      }
      final offsetTween = isBottom
          ? Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          : Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero);
      final blurSigma = 4.0 * curved.value;
      final slid = SlideTransition(
        position: offsetTween.animate(curved),
        child: child,
      );
      if (blurSigma <= 0.1) {
        return slid;
      }
      return BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: blurSigma,
          sigmaY: blurSigma,
          tileMode: ui.TileMode.clamp,
        ),
        child: slid,
      );
    },
  );
}
