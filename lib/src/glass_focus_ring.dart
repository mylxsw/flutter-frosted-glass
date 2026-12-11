import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_theme.dart';

/// Draws an unclipped outer focus ring around a glass control when keyboard
/// navigation focus is active.
class GlassFocusRing extends StatelessWidget {
  const GlassFocusRing({
    super.key,
    required this.focused,
    required this.borderRadius,
    required this.child,
    this.ringColor,
    this.borderWidth = 2,
    this.padding = const EdgeInsets.all(2),
  });

  final bool focused;
  final BorderRadiusGeometry borderRadius;
  final Widget child;
  final Color? ringColor;
  final double borderWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final resolvedRadius = borderRadius.resolve(Directionality.of(context));
    final outerRadius = resolvedRadius + BorderRadius.circular(4);
    final showRing =
        focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    return AnimatedContainer(
      duration: theme.reducedMotion
          ? const Duration(milliseconds: 120)
          : const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: outerRadius,
        border: Border.all(
          color: showRing
              ? (ringColor ?? theme.focusRingColor)
              : Colors.transparent,
          width: borderWidth,
        ),
      ),
      child: child,
    );
  }
}

/// Shared keyboard-focus, hover-sheen, and platform-minimum hit-target wrapper
/// used by interactive glass components.
class GlassInteractiveWrapper extends StatelessWidget {
  const GlassInteractiveWrapper({
    super.key,
    required this.enabled,
    required this.focused,
    required this.onFocusChange,
    required this.onHoverChange,
    required this.onPointerMove,
    required this.onActivate,
    required this.borderRadius,
    required this.child,
    this.cursor,
    this.minHitWidth,
    this.minHitHeight,
    this.shortcuts,
    this.actions,
    this.focusNode,
  });

  final bool enabled;
  final bool focused;
  final ValueChanged<bool> onFocusChange;
  final ValueChanged<bool> onHoverChange;
  final ValueChanged<Offset?> onPointerMove;
  final VoidCallback? onActivate;
  final BorderRadiusGeometry borderRadius;
  final Widget child;
  final MouseCursor? cursor;
  final double? minHitWidth;
  final double? minHitHeight;
  final Map<ShortcutActivator, Intent>? shortcuts;
  final Map<Type, Action<Intent>>? actions;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final minExtent = GlassTheme.minHitExtent(context);
    final effectiveCursor = enabled
        ? (cursor ?? SystemMouseCursors.click)
        : SystemMouseCursors.forbidden;

    final resolvedShortcuts =
        shortcuts ??
        const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        };

    final resolvedActions =
        actions ??
        <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (enabled) {
                onActivate?.call();
              }
              return null;
            },
          ),
        };

    return FocusableActionDetector(
      focusNode: focusNode,
      enabled: enabled,
      mouseCursor: effectiveCursor,
      shortcuts: resolvedShortcuts,
      actions: resolvedActions,
      onShowFocusHighlight: onFocusChange,
      onShowHoverHighlight: (hovering) {
        onHoverChange(hovering);
        if (!hovering) {
          onPointerMove(null);
        }
      },
      child: Listener(
        onPointerHover: enabled
            ? (event) => onPointerMove(event.localPosition)
            : null,
        onPointerMove: enabled
            ? (event) => onPointerMove(event.localPosition)
            : null,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: minHitWidth ?? minExtent,
            minHeight: minHitHeight ?? minExtent,
          ),
          child: GlassFocusRing(
            focused: enabled && focused,
            borderRadius: borderRadius,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Computes normalized local pointer alignment (`-1..1`) from [localPosition]
/// and widget [size], returning `null` when unavailable.
Alignment? normalizedPointerAlignment(Offset? localPosition, Size size) {
  if (localPosition == null || size.width <= 0 || size.height <= 0) {
    return null;
  }
  final dx = ((localPosition.dx / size.width) * 2 - 1).clamp(-1.0, 1.0);
  final dy = ((localPosition.dy / size.height) * 2 - 1).clamp(-1.0, 1.0);
  return Alignment(dx, dy);
}

/// Returns the laid-out [Size] of [key] when available, or [fallback].
Size renderedSizeOr(GlobalKey key, Size fallback) {
  final ro = key.currentContext?.findRenderObject();
  if (ro is RenderBox && ro.hasSize) {
    return ro.size;
  }
  return fallback;
}
