import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_focus_ring.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// Option item for [GlassSelect].
@immutable
class GlassSelectItem<T> {
  const GlassSelectItem({
    required this.value,
    required this.label,
    this.leading,
    this.enabled = true,
  });

  final T value;
  final String label;
  final Widget? leading;
  final bool enabled;
}

/// An anchored frosted-glass dropdown select using [OverlayPortal] and
/// viewport-aware upward/downward menu placement.
class GlassSelect<T> extends StatefulWidget {
  const GlassSelect({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.placeholder = 'Select an option',
    this.label,
    this.errorText,
    this.enabled = true,
    this.maxMenuHeight = 260,
    this.semanticLabel,
    this.useBackdropGroup = false,
  });

  final List<GlassSelectItem<T>> items;
  final T? value;
  final ValueChanged<T>? onChanged;
  final String placeholder;
  final String? label;
  final String? errorText;
  final bool enabled;
  final double maxMenuHeight;
  final String? semanticLabel;
  final bool useBackdropGroup;

  @override
  State<GlassSelect<T>> createState() => _GlassSelectState<T>();
}

class _GlassSelectState<T> extends State<GlassSelect<T>>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  final OverlayPortalController _portalController = OverlayPortalController();
  final GlobalKey _leaderKey = GlobalKey();
  final GlobalKey _triggerKey = GlobalKey();
  final FocusNode _triggerFocusNode = FocusNode(
    debugLabel: 'GlassSelectTrigger',
  );
  final FocusNode _menuFocusNode = FocusNode(debugLabel: 'GlassSelectMenu');
  late final AnimationController _menuController;

  bool _isOpen = false;
  bool _openUpward = false;
  double _triggerWidth = 220;
  int _highlightedIndex = -1;
  bool _focused = false;
  bool _hovered = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _menuController = AnimationController(
      vsync: this,
      value: 0.0,
      lowerBound: 0.0,
      upperBound: 1.15,
    );
  }

  @override
  void dispose() {
    _triggerFocusNode.dispose();
    _menuFocusNode.dispose();
    _menuController.dispose();
    super.dispose();
  }

  GlassSelectItem<T>? get _selectedItem {
    for (final item in widget.items) {
      if (item.value == widget.value) {
        return item;
      }
    }
    return null;
  }

  void _openMenu() {
    if (!_isInteractive || _isOpen || widget.items.isEmpty) {
      return;
    }
    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final pos = box.localToGlobal(Offset.zero);
      final mediaHeight = MediaQuery.sizeOf(context).height;
      final spaceBelow = mediaHeight - (pos.dy + box.size.height) - 16;
      final spaceAbove = pos.dy - 16;
      _triggerWidth = box.size.width;
      _openUpward = spaceBelow < 180 && spaceAbove > spaceBelow;
    }

    final currentIdx = widget.items.indexWhere(
      (item) => item.value == widget.value && item.enabled,
    );
    _highlightedIndex = currentIdx >= 0
        ? currentIdx
        : widget.items.indexWhere((item) => item.enabled);

    setState(() => _isOpen = true);
    _portalController.show();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isOpen) {
        _menuFocusNode.requestFocus();
      }
    });
    GlassMotion.animateSpring(
      _menuController,
      target: 1.0,
      spring: GlassMotion.gentle,
      reducedMotion: GlassMotion.shouldReduceMotion(context),
    );
  }

  Future<void> _closeMenu({bool restoreFocus = true}) async {
    if (!_isOpen) {
      return;
    }
    final reduced = GlassMotion.shouldReduceMotion(context);
    await _menuController.animateTo(
      0.0,
      duration: reduced
          ? GlassMotion.reducedDuration
          : const Duration(milliseconds: 120),
      curve: Curves.easeOut,
    );
    if (!mounted) {
      return;
    }
    _portalController.hide();
    setState(() => _isOpen = false);
    if (restoreFocus && _triggerFocusNode.canRequestFocus) {
      _triggerFocusNode.requestFocus();
    }
  }

  void _moveHighlight(int delta) {
    if (!_isOpen) {
      _openMenu();
      return;
    }
    if (widget.items.isEmpty) {
      return;
    }
    final start = _highlightedIndex < 0 ? 0 : _highlightedIndex;
    for (var step = 1; step <= widget.items.length; step++) {
      final candidate = (start + delta * step) % widget.items.length;
      final wrapped = candidate < 0
          ? candidate + widget.items.length
          : candidate;
      if (widget.items[wrapped].enabled) {
        setState(() => _highlightedIndex = wrapped);
        return;
      }
    }
  }

  void _selectIndex(int index) {
    if (index < 0 || index >= widget.items.length) {
      return;
    }
    final item = widget.items[index];
    if (!item.enabled) {
      return;
    }
    if (GlassTheme.isTouchPlatform(context)) {
      HapticFeedback.selectionClick();
    }
    widget.onChanged?.call(item.value);
    _closeMenu();
  }

  Widget _surface(GlassThemeData theme, GlassSurface fallback) {
    if (!LiquidLens.available(context) ||
        theme.highContrast ||
        widget.errorText?.isNotEmpty == true) {
      return fallback;
    }
    return AnimatedBuilder(
      animation: _menuController,
      child: fallback.child,
      builder: (context, child) {
        final t = _menuController.value.clamp(0.0, 1.0);
        return LiquidLens.wrap(
          context,
          child!,
          LensLight(
            radius: 24,
            press: _hovered ? .5 : .15,
            growth: Offset(2 * t, 1 * t),
            neck: (_openUpward ? -1 : 1) * 4 * t * (1 - t),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final selected = _selectedItem;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;

    final borderColor = hasError
        ? theme.danger
        : (_isOpen || _hovered) && _isInteractive
        ? theme.accent
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              color: widget.enabled ? theme.primaryInk : theme.disabledInk,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        OverlayPortal(
          controller: _portalController,
          overlayChildBuilder: (overlayContext) => _buildOverlay(theme),
          child: CompositedTransformTarget(
            key: _leaderKey,
            link: _layerLink,
            child: Semantics(
              button: true,
              expanded: _isOpen,
              enabled: _isInteractive,
              label: widget.semanticLabel ?? widget.label ?? widget.placeholder,
              value: selected?.label ?? widget.placeholder,
              child: GlassInteractiveWrapper(
                focusNode: _triggerFocusNode,
                enabled: _isInteractive,
                focused: _focused,
                borderRadius: GlassRadii.mdRadius,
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
                shortcuts: const <ShortcutActivator, Intent>{
                  SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
                  SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
                  SingleActivator(LogicalKeyboardKey.arrowDown):
                      _SelectMoveIntent(1),
                  SingleActivator(LogicalKeyboardKey.arrowUp):
                      _SelectMoveIntent(-1),
                  SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
                },
                actions: <Type, Action<Intent>>{
                  ActivateIntent: CallbackAction<ActivateIntent>(
                    onInvoke: (_) {
                      if (_isOpen && _highlightedIndex >= 0) {
                        _selectIndex(_highlightedIndex);
                      } else if (_isOpen) {
                        _closeMenu();
                      } else {
                        _openMenu();
                      }
                      return null;
                    },
                  ),
                  _SelectMoveIntent: CallbackAction<_SelectMoveIntent>(
                    onInvoke: (intent) {
                      _moveHighlight(intent.delta);
                      return null;
                    },
                  ),
                  DismissIntent: CallbackAction<DismissIntent>(
                    onInvoke: (_) {
                      _closeMenu();
                      return null;
                    },
                  ),
                },
                onActivate: () => _isOpen ? _closeMenu() : _openMenu(),
                child: GestureDetector(
                  key: _triggerKey,
                  behavior: HitTestBehavior.opaque,
                  onTap: _isInteractive
                      ? () => _isOpen ? _closeMenu() : _openMenu()
                      : null,
                  child: _surface(
                    theme,
                    GlassSurface(
                      lensDepth: 0,
                      tier: GlassMaterialTier.regular,
                      borderRadius: GlassRadii.mdRadius,
                      borderColor: borderColor,
                      useBackdropGroup: widget.useBackdropGroup,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              if (selected?.leading != null) ...[
                                IconTheme.merge(
                                  data: IconThemeData(
                                    size: 18,
                                    color: widget.enabled
                                        ? theme.accent
                                        : theme.disabledInk,
                                  ),
                                  child: selected!.leading!,
                                ),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: Text(
                                  selected?.label ?? widget.placeholder,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: !widget.enabled
                                        ? theme.disabledInk
                                        : selected != null
                                        ? theme.primaryInk
                                        : theme.secondaryInk,
                                    fontSize: 14,
                                    fontWeight: selected != null
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              AnimatedRotation(
                                turns: _isOpen ? 0.5 : 0.0,
                                duration: theme.reducedMotion
                                    ? GlassMotion.reducedDuration
                                    : const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 20,
                                  color: widget.enabled
                                      ? theme.secondaryInk
                                      : theme.disabledInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              widget.errorText!,
              style: TextStyle(
                color: theme.danger,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOverlay(GlassThemeData theme) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => _closeMenu(restoreFocus: false),
            child: const SizedBox.expand(),
          ),
        ),
        CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          targetAnchor: _openUpward ? Alignment.topLeft : Alignment.bottomLeft,
          followerAnchor: _openUpward
              ? Alignment.bottomLeft
              : Alignment.topLeft,
          offset: Offset(0, _openUpward ? -6 : 6),
          child: Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
              SingleActivator(LogicalKeyboardKey.period, meta: true):
                  DismissIntent(),
              SingleActivator(LogicalKeyboardKey.arrowDown): _SelectMoveIntent(
                1,
              ),
              SingleActivator(LogicalKeyboardKey.arrowUp): _SelectMoveIntent(
                -1,
              ),
              SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                DismissIntent: CallbackAction<DismissIntent>(
                  onInvoke: (_) {
                    _closeMenu(restoreFocus: true);
                    return null;
                  },
                ),
                _SelectMoveIntent: CallbackAction<_SelectMoveIntent>(
                  onInvoke: (intent) {
                    _moveHighlight(intent.delta);
                    return null;
                  },
                ),
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    if (_highlightedIndex >= 0) {
                      _selectIndex(_highlightedIndex);
                    } else {
                      _closeMenu(restoreFocus: true);
                    }
                    return null;
                  },
                ),
              },
              child: Focus(
                focusNode: _menuFocusNode,
                autofocus: true,
                child: Material(
                  type: MaterialType.transparency,
                  child: AnimatedBuilder(
                    animation: _menuController,
                    builder: (context, _) {
                      final t = _menuController.value.clamp(0.0, 1.0);
                      final items = SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < widget.items.length; i++)
                              _buildMenuItem(theme, i),
                          ],
                        ),
                      );
                      if (LiquidLens.available(context) &&
                          !theme.highContrast &&
                          widget.errorText?.isNotEmpty != true) {
                        final edge = _openUpward
                            ? Alignment.bottomCenter
                            : Alignment.topCenter;
                        final swell = 4 * t * (1 - t);
                        final radius = BorderRadius.circular(24);
                        return SizedBox(
                          width: _triggerWidth,
                          child: Align(
                            alignment: edge,
                            heightFactor: 1,
                            child: SizedBox(
                              width: _triggerWidth * (1 - .17 * swell),
                              child: LiquidLens.wrap(
                                context,
                                ClipRRect(
                                  borderRadius: radius,
                                  child: Align(
                                    alignment: edge,
                                    heightFactor: t,
                                    child: Opacity(
                                      opacity: ((t - .35) / .65).clamp(
                                        0.0,
                                        1.0,
                                      ),
                                      child: Container(
                                        color:
                                            (theme.isDark
                                                    ? const Color(0xff242426)
                                                    : Colors.white)
                                                .withValues(alpha: .64),
                                        constraints: BoxConstraints(
                                          maxHeight: widget.maxMenuHeight,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6,
                                        ),
                                        child: items,
                                      ),
                                    ),
                                  ),
                                ),
                                LensLight(
                                  radius: 24,
                                  menuAnchor: _leaderKey,
                                  upward: _openUpward,
                                  neck: (_openUpward ? 1 : -1) * swell,
                                  press: swell,
                                ),
                              ),
                            ),
                          ),
                        );
                      }
                      final scale = theme.reducedMotion
                          ? 1.0
                          : 0.94 + 0.06 * _menuController.value;
                      return Transform.scale(
                        scale: scale,
                        alignment: _openUpward
                            ? Alignment.bottomCenter
                            : Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: _triggerWidth,
                            maxWidth: _triggerWidth,
                            maxHeight: widget.maxMenuHeight,
                          ),
                          child: GlassSurface(
                            lensDepth: 0,
                            tier: GlassMaterialTier.prominent,
                            borderRadius: GlassRadii.mdRadius,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            surfaceOpacity: t,
                            child: items,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMenuItem(GlassThemeData theme, int index) {
    final item = widget.items[index];
    final isSelected = item.value == widget.value;
    final isHighlighted = _highlightedIndex == index;
    final ink = !item.enabled
        ? theme.disabledInk
        : isSelected
        ? theme.accent
        : theme.primaryInk;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: item.enabled,
      label: item.label,
      child: MouseRegion(
        onEnter: item.enabled
            ? (_) => setState(() => _highlightedIndex = index)
            : null,
        cursor: item.enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: item.enabled ? () => _selectIndex(index) : null,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: GlassRadii.smRadius,
              color: isSelected
                  ? theme.accent.withValues(alpha: theme.isDark ? 0.22 : 0.14)
                  : isHighlighted
                  ? (theme.isDark
                        ? const Color(0x1FFFFFFF)
                        : const Color(0x12000000))
                  : Colors.transparent,
            ),
            child: Row(
              children: [
                if (item.leading != null) ...[
                  IconTheme.merge(
                    data: IconThemeData(size: 18, color: ink),
                    child: item.leading!,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ink,
                      fontSize: 14,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_rounded, size: 17, color: theme.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectMoveIntent extends Intent {
  const _SelectMoveIntent(this.delta);
  final int delta;
}
