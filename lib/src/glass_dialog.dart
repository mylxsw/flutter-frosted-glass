import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';

/// A prominent frosted-glass modal dialog pane that can also be embedded
/// inline inside a preview stage.
class GlassDialog extends StatelessWidget {
  const GlassDialog({
    super.key,
    this.title,
    this.content,
    this.actions = const [],
    this.maxWidth = 440,
    this.tier = GlassMaterialTier.prominent,
    this.semanticLabel,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget> actions;
  final double maxWidth;
  final GlassMaterialTier tier;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);

    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      namesRoute: true,
      label: semanticLabel ?? 'Dialog',
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Material(
          type: MaterialType.transparency,
          child: GlassSurface(
            tier: tier,
            borderRadius: GlassRadii.xlRadius,
            padding: const EdgeInsets.all(GlassSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null) ...[
                  DefaultTextStyle.merge(
                    style: TextStyle(
                      color: theme.primaryInk,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                    child: title!,
                  ),
                  const SizedBox(height: GlassSpacing.sm),
                ],
                if (content != null)
                  Flexible(
                    child: SingleChildScrollView(
                      child: DefaultTextStyle.merge(
                        style: TextStyle(
                          color: theme.secondaryInk,
                          fontSize: 14,
                          height: 1.48,
                        ),
                        child: content!,
                      ),
                    ),
                  ),
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: GlassSpacing.lg),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: GlassSpacing.xs,
                    runSpacing: GlassSpacing.xs,
                    children: actions,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Displays a [GlassDialog] over a dimmed and lightly blurred backdrop scrim
/// with a gentle spring rise animation (honoring reduced motion).
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  Widget? title,
  Widget? content,
  List<Widget> actions = const [],
  WidgetBuilder? builder,
  bool barrierDismissible = true,
  double maxWidth = 440,
}) {
  final theme = GlassTheme.of(context);
  final reduced = theme.reducedMotion;

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x590B1517),
    transitionDuration: reduced
        ? GlassMotion.reducedDuration
        : const Duration(milliseconds: 260),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final dialog =
          builder?.call(dialogContext) ??
          GlassDialog(
            title: title,
            content: content,
            actions: actions,
            maxWidth: maxWidth,
          );
      return SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(GlassSpacing.lg),
            child: dialog,
          ),
        ),
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final blurSigma = reduced ? 0.0 : 6.0 * curved.value;

      Widget animatedDialog = FadeTransition(opacity: curved, child: child);
      if (!reduced) {
        final scale = ui.lerpDouble(0.94, 1.0, curved.value) ?? 1.0;
        final dy = ui.lerpDouble(16.0, 0.0, curved.value) ?? 0.0;
        animatedDialog = Transform.translate(
          offset: Offset(0, dy),
          child: Transform.scale(scale: scale, child: animatedDialog),
        );
      }

      if (blurSigma <= 0.1) {
        return animatedDialog;
      }

      return BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: blurSigma,
          sigmaY: blurSigma,
          tileMode: ui.TileMode.clamp,
        ),
        child: animatedDialog,
      );
    },
  );
}
