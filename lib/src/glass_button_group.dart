import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// Item descriptor for [GlassButtonGroup].
@immutable
class GlassButtonGroupItem {
  const GlassButtonGroupItem({
    this.label,
    this.icon,
    this.onPressed,
    this.selected = false,
    this.enabled = true,
    this.semanticLabel,
  }) : assert(label != null || icon != null);

  final String? label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool selected;
  final bool enabled;
  final String? semanticLabel;
}

/// A unified frosted-glass toolbar group sharing one continuous bounded blur
/// surface, internal hairline dividers, pointer sheen, and roving keyboard focus.
class GlassButtonGroup extends StatefulWidget {
  const GlassButtonGroup({
    super.key,
    required this.items,
    this.axis = Axis.horizontal,
    this.size = GlassControlSize.md,
    this.tier = GlassMaterialTier.regular,
    this.borderRadius,
    this.useBackdropGroup = false,
  });

  final List<GlassButtonGroupItem> items;
  final Axis axis;
  final GlassControlSize size;
  final GlassMaterialTier tier;
  final BorderRadiusGeometry? borderRadius;
  final bool useBackdropGroup;

  @override
  State<GlassButtonGroup> createState() => _GlassButtonGroupState();
}

class _GlassButtonGroupState extends State<GlassButtonGroup> {
  final GlobalKey _surfaceKey = GlobalKey();
  final List<FocusNode> _focusNodes = [];
  int? _hoveredIndex;
  int? _pressedIndex;
  int? _focusedIndex;
  Offset? _pointerPos;

  @override
  void initState() {
    super.initState();
    _syncFocusNodes();
  }

  @override
  void didUpdateWidget(GlassButtonGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _syncFocusNodes();
    }
  }

  void _syncFocusNodes() {
    while (_focusNodes.length < widget.items.length) {
      _focusNodes.add(FocusNode());
    }
    while (_focusNodes.length > widget.items.length) {
      _focusNodes.removeLast().dispose();
    }
  }

  @override
  void dispose() {
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _moveFocus(int currentIndex, int delta) {
    if (widget.items.isEmpty) {
      return;
    }
    for (var step = 1; step <= widget.items.length; step++) {
      final candidate = (currentIndex + delta * step) % widget.items.length;
      final wrapped = candidate < 0
          ? candidate + widget.items.length
          : candidate;
      final item = widget.items[wrapped];
      if (item.enabled && item.onPressed != null) {
        _focusNodes[wrapped].requestFocus();
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final radius =
        widget.borderRadius ??
        (widget.axis == Axis.horizontal
            ? GlassRadii.pillRadius
            : GlassRadii.mdRadius);
    final height = GlassTheme.controlHeight(widget.size);

    return FocusTraversalGroup(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final actualSize = renderedSizeOr(
            _surfaceKey,
            Size(
              constraints.hasBoundedWidth ? constraints.maxWidth : 280,
              widget.axis == Axis.horizontal
                  ? height
                  : height * widget.items.length,
            ),
          );

          final children = <Widget>[];
          for (var i = 0; i < widget.items.length; i++) {
            if (i > 0) {
              children.add(
                widget.axis == Axis.horizontal
                    ? Container(
                        width: 1,
                        height: height * 0.52,
                        color: theme.hairlineColor,
                      )
                    : Container(
                        height: 1,
                        width: double.infinity,
                        color: theme.hairlineColor,
                      ),
              );
            }
            children.add(_buildSegment(context, theme, i, height));
          }

          return Listener(
            onPointerHover: (e) =>
                setState(() => _pointerPos = e.localPosition),
            onPointerMove: (e) => setState(() => _pointerPos = e.localPosition),
            child: MouseRegion(
              onExit: (_) => setState(() {
                _hoveredIndex = null;
                _pointerPos = null;
              }),
              child: GlassSurface(
                key: _surfaceKey,
                lensDepth: _pressedIndex != null
                    ? 1.45
                    : _hoveredIndex != null
                    ? 1.2
                    : .85,
                tier: widget.tier,
                borderRadius: radius,
                useBackdropGroup: widget.useBackdropGroup,
                hoverAlignment: normalizedPointerAlignment(
                  _pointerPos,
                  actualSize,
                ),
                hoverIntensity: _hoveredIndex != null ? 1.0 : 0.0,
                child: widget.axis == Axis.horizontal
                    ? IntrinsicHeight(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      )
                    : IntrinsicWidth(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSegment(
    BuildContext context,
    GlassThemeData theme,
    int index,
    double height,
  ) {
    final item = widget.items[index];
    final active = item.enabled && item.onPressed != null;
    final isHovered = _hoveredIndex == index && active;
    final isPressed = _pressedIndex == index && active;
    final isFocused =
        _focusedIndex == index &&
        active &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    final ink = !active
        ? theme.disabledInk
        : item.selected
        ? theme.primaryInk
        : theme.primaryInk.withValues(alpha: 0.88);

    final lens =
        active &&
        (isPressed || item.selected) &&
        !theme.highContrast &&
        LiquidLens.available(context);
    final bgColor = isPressed
        ? (theme.isDark ? const Color(0x33FFFFFF) : const Color(0xD9FFFFFF))
        : item.selected
        ? (theme.isDark ? const Color(0x2BFFFFFF) : const Color(0xF2FFFFFF))
        : isHovered
        ? (theme.isDark ? const Color(0x18FFFFFF) : const Color(0x73FFFFFF))
        : Colors.transparent;

    final segmentRadius = widget.axis == Axis.horizontal
        ? GlassRadii.pillRadius
        : GlassRadii.mdRadius;

    final prevKey = widget.axis == Axis.horizontal
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowUp;
    final nextKey = widget.axis == Axis.horizontal
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowDown;

    return Semantics(
      button: true,
      enabled: active,
      selected: item.selected,
      label: item.semanticLabel ?? item.label,
      child: FocusableActionDetector(
        enabled: active,
        focusNode: _focusNodes[index],
        mouseCursor: active
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        shortcuts: <ShortcutActivator, Intent>{
          const SingleActivator(LogicalKeyboardKey.enter):
              const ActivateIntent(),
          const SingleActivator(LogicalKeyboardKey.space):
              const ActivateIntent(),
          SingleActivator(prevKey): const _MoveGroupFocusIntent(-1),
          SingleActivator(nextKey): const _MoveGroupFocusIntent(1),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (active) {
                if (GlassTheme.isTouchPlatform(context)) {
                  HapticFeedback.selectionClick();
                }
                item.onPressed?.call();
              }
              return null;
            },
          ),
          _MoveGroupFocusIntent: CallbackAction<_MoveGroupFocusIntent>(
            onInvoke: (intent) {
              _moveFocus(index, intent.delta);
              return null;
            },
          ),
        },
        onShowFocusHighlight: (focused) {
          setState(() => _focusedIndex = focused ? index : null);
        },
        onShowHoverHighlight: (hovered) {
          setState(() {
            if (hovered) {
              _hoveredIndex = index;
            } else if (_hoveredIndex == index) {
              _hoveredIndex = null;
            }
          });
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: active
              ? (_) {
                  _focusNodes[index].requestFocus();
                  setState(() => _pressedIndex = index);
                }
              : null,
          onTapUp: active ? (_) => setState(() => _pressedIndex = null) : null,
          onTapCancel: active
              ? () => setState(() => _pressedIndex = null)
              : null,
          onTap: active
              ? () {
                  if (GlassTheme.isTouchPlatform(context)) {
                    HapticFeedback.selectionClick();
                  }
                  item.onPressed?.call();
                }
              : null,
          child: Builder(
            builder: (context) {
              final face = AnimatedContainer(
                duration: theme.reducedMotion
                    ? GlassMotion.reducedDuration
                    : const Duration(milliseconds: 140),
                margin: const EdgeInsets.all(3),
                constraints: BoxConstraints(
                  minHeight: height - 6,
                  minWidth: GlassTheme.minHitExtent(context) - 4,
                ),
                padding: EdgeInsets.symmetric(
                  horizontal: item.label != null ? 14 : 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: lens
                      ? bgColor.withValues(alpha: theme.isDark ? .13 : .16)
                      : bgColor,
                  borderRadius: segmentRadius,
                  boxShadow: item.selected && active
                      ? [
                          BoxShadow(
                            color: theme.isDark
                                ? const Color(0x33000000)
                                : const Color(0x14000000),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                  border: isFocused
                      ? Border.all(color: theme.focusRingColor, width: 2)
                      : item.selected && active
                      ? Border.all(
                          color: theme.isDark
                              ? const Color(0x26FFFFFF)
                              : const Color(0x0D000000),
                        )
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (item.icon != null)
                      Icon(item.icon, size: 17, color: ink),
                    if (item.icon != null && item.label != null)
                      const SizedBox(width: 6),
                    if (item.label != null)
                      Flexible(
                        child: Text(
                          item.label!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ink,
                            fontSize: widget.size == GlassControlSize.sm
                                ? 12.5
                                : 13.5,
                            fontWeight: item.selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              );
              return lens
                  ? LiquidLens.wrap(
                      context,
                      face,
                      LensLight(
                        growth: const Offset(-3, -3),
                        radius: segmentRadius.topLeft.x,
                        press: isPressed ? 1 : .3,
                      ),
                    )
                  : face;
            },
          ),
        ),
      ),
    );
  }
}

class _MoveGroupFocusIntent extends Intent {
  const _MoveGroupFocusIntent(this.delta);
  final int delta;
}
