import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    this.surfaceOpacity = 1.0,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget> actions;
  final double maxWidth;
  final GlassMaterialTier tier;
  final String? semanticLabel;
  final double surfaceOpacity;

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
            lensDepth: .95,
            tier: tier,
            borderRadius: GlassRadii.xlRadius,
            padding: const EdgeInsets.all(GlassSpacing.lg),
            surfaceOpacity: surfaceOpacity,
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
  bool useRootNavigator = true,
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
    useRootNavigator: useRootNavigator,
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: const Color(0x4D000000),
    transitionDuration: reduced
        ? GlassMotion.reducedDuration
        : const Duration(milliseconds: 280),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return AnimatedBuilder(
        animation: curved,
        builder: (ctx, _) {
          final dialog =
              builder?.call(dialogContext) ??
              GlassDialog(
                title: title,
                content: content,
                actions: actions,
                maxWidth: maxWidth,
                surfaceOpacity: curved.value.clamp(0.0, 1.0),
              );
          return Shortcuts(
            shortcuts: barrierDismissible
                ? const <ShortcutActivator, Intent>{
                    SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
                    SingleActivator(LogicalKeyboardKey.period, meta: true):
                        DismissIntent(),
                  }
                : const <ShortcutActivator, Intent>{},
            child: Actions(
              actions: <Type, Action<Intent>>{
                DismissIntent: CallbackAction<DismissIntent>(
                  onInvoke: (_) {
                    if (barrierDismissible) {
                      Navigator.of(dialogContext).maybePop();
                    }
                    return null;
                  },
                ),
              },
              child: Focus(
                autofocus: true,
                child: SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(GlassSpacing.lg),
                      child: dialog,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
    transitionBuilder: (dialogContext, animation, secondaryAnimation, child) {
      if (reduced) {
        return child;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      final scale = ui.lerpDouble(0.92, 1.0, curved.value) ?? 1.0;
      final dy = ui.lerpDouble(14.0, 0.0, curved.value.clamp(0.0, 1.0)) ?? 0.0;
      return Transform.translate(
        offset: Offset(0, dy),
        child: Transform.scale(scale: scale, child: child),
      );
    },
  );
}
