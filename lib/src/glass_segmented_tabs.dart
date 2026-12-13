import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// Segment descriptor for [GlassSegmentedTabs].
@immutable
class GlassTabItem {
  const GlassTabItem({
    required this.label,
    this.icon,
    this.enabled = true,
    this.semanticLabel,
  });

  final String label;
  final IconData? icon;
  final bool enabled;
  final String? semanticLabel;
}

/// Frosted segmented tabs with a spring-driven floating glass lens that travels
/// smoothly across segments and supports tap, drag-scrubbing, and arrow keys.
class GlassSegmentedTabs extends StatefulWidget {
  const GlassSegmentedTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onChanged,
    this.size = GlassControlSize.md,
    this.expanded = false,
    this.enabled = true,
    this.useBackdropGroup = false,
  }) : assert(tabs.length > 0);

  final List<GlassTabItem> tabs;
  final int selectedIndex;
  final ValueChanged<int>? onChanged;
  final GlassControlSize size;
  final bool expanded;
  final bool enabled;
  final bool useBackdropGroup;

  @override
  State<GlassSegmentedTabs> createState() => _GlassSegmentedTabsState();
}

class _GlassSegmentedTabsState extends State<GlassSegmentedTabs>
    with SingleTickerProviderStateMixin {
  static const double _trackPadding = 4;

  late final AnimationController _lensController;
  final GlobalKey _stackKey = GlobalKey();
  late List<GlobalKey> _tabKeys;
  late List<FocusNode> _focusNodes;

  List<Rect> _tabRects = const [];
  double _fromLeft = 0;
  double _fromWidth = 0;
  double _toLeft = 0;
  double _toWidth = 0;
  int? _focusedIndex;
  bool _held = false;
  bool _scrubbing = false;

  bool get _isInteractive => widget.enabled && widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _lensController = AnimationController(vsync: this, value: 1.0);
    _tabKeys = List.generate(widget.tabs.length, (_) => GlobalKey());
    _focusNodes = List.generate(widget.tabs.length, (_) => FocusNode());
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _measureTabs(snap: true),
    );
  }

  @override
  void didUpdateWidget(GlassSegmentedTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    final labelsChanged =
        oldWidget.tabs.length != widget.tabs.length ||
        Iterable.generate(
          widget.tabs.length,
          (i) =>
              oldWidget.tabs[i].label != widget.tabs[i].label ||
              (oldWidget.tabs[i].icon == null) != (widget.tabs[i].icon == null),
        ).any((changed) => changed);
    if (oldWidget.tabs.length != widget.tabs.length) {
      _tabKeys = List.generate(widget.tabs.length, (_) => GlobalKey());
      while (_focusNodes.length < widget.tabs.length) {
        _focusNodes.add(FocusNode());
      }
      while (_focusNodes.length > widget.tabs.length) {
        _focusNodes.removeLast().dispose();
      }
      _tabRects = const [];
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _measureTabs(snap: true),
      );
    } else if (labelsChanged ||
        oldWidget.selectedIndex != widget.selectedIndex ||
        oldWidget.expanded != widget.expanded ||
        oldWidget.size != widget.size) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _measureTabs(
          snap:
              labelsChanged ||
              oldWidget.expanded != widget.expanded ||
              oldWidget.size != widget.size,
        ),
      );
    }
  }

  @override
  void dispose() {
    _lensController.dispose();
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _measureTabs({bool snap = false}) {
    if (!mounted) {
      return;
    }
    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || !stackBox.hasSize) {
      return;
    }

    final measured = <Rect>[];
    for (final key in _tabKeys) {
      final box = key.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) {
        return;
      }
      final offset = box.localToGlobal(Offset.zero, ancestor: stackBox);
      measured.add(offset & box.size);
    }

    final safeIndex = widget.selectedIndex.clamp(0, measured.length - 1);
    final targetRect = measured[safeIndex];

    if (_tabRects.isEmpty || snap) {
      setState(() {
        _tabRects = measured;
        _fromLeft = targetRect.left;
        _fromWidth = targetRect.width;
        _toLeft = targetRect.left;
        _toWidth = targetRect.width;
      });
      _lensController.value = 1.0;
      return;
    }

    final currentLeft =
        _fromLeft + (_toLeft - _fromLeft) * _lensController.value;
    final currentWidth =
        _fromWidth + (_toWidth - _fromWidth) * _lensController.value;

    setState(() {
      _tabRects = measured;
      _fromLeft = currentLeft;
      _fromWidth = currentWidth;
      _toLeft = targetRect.left;
      _toWidth = targetRect.width;
    });

    _lensController.value = 0.0;
    GlassMotion.animateSpring(
      _lensController,
      target: 1.0,
      spring: GlassMotion.tactile,
      reducedMotion: GlassMotion.shouldReduceMotion(context),
    );
  }

  void _selectIndex(int index) {
    if (!_isInteractive) {
      return;
    }
    if (index < 0 || index >= widget.tabs.length) {
      return;
    }
    final tab = widget.tabs[index];
    if (!tab.enabled) {
      return;
    }
    _focusNodes[index].requestFocus();
    if (index == widget.selectedIndex) {
      return;
    }
    if (GlassTheme.isTouchPlatform(context)) {
      HapticFeedback.selectionClick();
    }
    widget.onChanged?.call(index);
  }

  void _stepSelection(int delta) {
    if (!_isInteractive) {
      return;
    }
    for (var step = 1; step <= widget.tabs.length; step++) {
      final idx = (widget.selectedIndex + delta * step) % widget.tabs.length;
      final wrapped = idx < 0 ? idx + widget.tabs.length : idx;
      if (widget.tabs[wrapped].enabled) {
        _focusNodes[wrapped].requestFocus();
        _selectIndex(wrapped);
        return;
      }
    }
  }

  void _handleScrub(Offset localPosition) {
    if (!_isInteractive || _tabRects.isEmpty) {
      return;
    }
    for (var i = 0; i < _tabRects.length; i++) {
      final rect = _tabRects[i];
      if (localPosition.dx >= rect.left && localPosition.dx <= rect.right) {
        if (widget.tabs[i].enabled && i != widget.selectedIndex) {
          _selectIndex(i);
        }
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final liquid = LiquidLens.available(context) && !theme.highContrast;
    final height = GlassTheme.controlHeight(widget.size);
    final lensHeight = height - _trackPadding * 2;
    final safeIndex = widget.selectedIndex.clamp(0, widget.tabs.length - 1);

    // Keep the backdrop visible while giving labels a consistent light or
    // dark ground even when the underlying artwork has strong contrast.
    final well = theme.primaryInk.withValues(alpha: theme.isDark ? .14 : .065);
    final trackTint = theme.isDark
        ? const Color(0xC2151518)
        : const Color(0xB3E2E2E6);

    return FocusTraversalGroup(
      child: NotificationListener<SizeChangedLayoutNotification>(
        onNotification: (_) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _measureTabs(snap: true),
          );
          return false;
        },
        child: SizeChangedLayoutNotifier(
          child: GlassSurface(
            lensDepth: .65,
            tier: GlassMaterialTier.subtle,
            blurSigma: 0,
            tint: liquid ? well : trackTint,
            clipBehavior: liquid ? Clip.none : Clip.antiAlias,
            borderColor: theme.highContrast
                ? theme.primaryInk.withValues(alpha: 0.65)
                : Colors.transparent,
            showSpecularRim: theme.highContrast,
            showShadow: false,
            borderRadius: GlassRadii.pillRadius,
            useBackdropGroup: widget.useBackdropGroup,
            padding: const EdgeInsets.all(_trackPadding),
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTapDown: liquid && _isInteractive
                  ? (_) => setState(() => _held = true)
                  : null,
              onTapCancel: liquid ? () => setState(() => _held = false) : null,
              onTapUp: liquid ? (_) => setState(() => _held = false) : null,
              onHorizontalDragStart: _isInteractive
                  ? (details) {
                      setState(() => _scrubbing = true);
                      _handleScrub(details.localPosition);
                    }
                  : null,
              onHorizontalDragUpdate: _isInteractive
                  ? (details) => _handleScrub(details.localPosition)
                  : null,
              onHorizontalDragEnd: _isInteractive
                  ? (_) => setState(() => _scrubbing = false)
                  : null,
              onHorizontalDragCancel: _isInteractive
                  ? () => setState(() => _scrubbing = false)
                  : null,
              child: SizedBox(
                height: lensHeight,
                child: Stack(
                  key: _stackKey,
                  clipBehavior: Clip.none,
                  children: [
                    if (_tabRects.length == widget.tabs.length)
                      AnimatedBuilder(
                        animation: _lensController,
                        builder: (context, _) {
                          final t = _lensController.value;
                          final travelProgress = (1.0 - (t - 0.5).abs() * 2)
                              .clamp(0.0, 1.0);
                          final travelMix = theme.reducedMotion
                              ? 0.0
                              : (_scrubbing ? 1.0 : travelProgress);
                          final swellX = travelMix * 3.0;
                          final swellY = travelMix * 1.5;
                          final left =
                              (_fromLeft + (_toLeft - _fromLeft) * t) - swellX;
                          final width =
                              (_fromWidth + (_toWidth - _fromWidth) * t) +
                              swellX * 2;
                          final top = -swellY;
                          final h = (lensHeight + swellY * 2).clamp(
                            20.0,
                            lensHeight + 4.0,
                          );

                          final restTint = theme.isDark
                              ? const Color(0xFF404040)
                              : const Color(0xFFFFFFFF);
                          final travelTint = theme.isDark
                              ? const Color(0x52FFFFFF)
                              : const Color(0x70FFFFFF);
                          final lensTint = Color.lerp(
                            restTint,
                            travelTint,
                            travelMix,
                          )!;
                          final lensSigma = travelMix > 0.02
                              ? (theme.isDark ? 12.0 : 8.0 * travelMix)
                              : (theme.isDark ? 10.0 : 0.0);

                          return Positioned(
                            left: left,
                            top: top,
                            width: width.clamp(24.0, 2000.0),
                            height: h,
                            child: liquid
                                ? TweenAnimationBuilder<double>(
                                    tween: Tween(
                                      end:
                                          !theme.reducedMotion &&
                                              (_held || _scrubbing)
                                          ? 1.0
                                          : 0.0,
                                    ),
                                    duration: theme.reducedMotion
                                        ? Duration.zero
                                        : const Duration(milliseconds: 145),
                                    builder: (context, held, child) {
                                      final mix =
                                          1 - (1 - held) * (1 - travelMix);
                                      return LiquidLens.wrap(
                                        context,
                                        const SizedBox.expand(),
                                        LensLight(
                                          thumb: true,
                                          press: mix,
                                          done: theme.isDark ? 1 - mix : 0,
                                          success: const Color(0xff48484c),
                                          growth: Offset(2 * mix, 5 * mix),
                                          paintTrack: (canvas) {
                                            final stack =
                                                _stackKey.currentContext!
                                                        .findRenderObject()!
                                                    as RenderBox;
                                            final bounds =
                                                (Offset(
                                                          -left - width / 2,
                                                          -top - h / 2,
                                                        ) &
                                                        stack.size)
                                                    .inflate(_trackPadding);
                                            canvas.drawRRect(
                                              GlassRadii.pillRadius
                                                  .toRRect(bounds)
                                                  .scaleRadii(),
                                              Paint()..color = liquidTint(well),
                                            );
                                          },
                                        ),
                                      );
                                    },
                                  )
                                : GlassSurface(
                                    lensDepth: .65,
                                    tier: GlassMaterialTier.prominent,
                                    blurSigma: lensSigma,
                                    tint: lensTint,
                                    borderRadius: GlassRadii.pillRadius,
                                    useBackdropGroup: false,
                                    showShadow: true,
                                    borderColor: theme.isDark
                                        ? Color.lerp(
                                            const Color(0x29FFFFFF),
                                            const Color(0x5CFFFFFF),
                                            travelMix,
                                          )
                                        : Color.lerp(
                                            const Color(0x0D000000),
                                            const Color(0x33FFFFFF),
                                            travelMix,
                                          ),
                                    child: const SizedBox.expand(),
                                  ),
                          );
                        },
                      ),
                    Row(
                      mainAxisSize: widget.expanded
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      children: [
                        for (var i = 0; i < widget.tabs.length; i++)
                          if (widget.expanded)
                            Expanded(
                              child: _buildTabItem(
                                context,
                                theme,
                                i,
                                i == safeIndex,
                                lensHeight,
                              ),
                            )
                          else
                            Flexible(
                              fit: FlexFit.loose,
                              child: _buildTabItem(
                                context,
                                theme,
                                i,
                                i == safeIndex,
                                lensHeight,
                              ),
                            ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem(
    BuildContext context,
    GlassThemeData theme,
    int index,
    bool selected,
    double height,
  ) {
    final tab = widget.tabs[index];
    final active = _isInteractive && tab.enabled;
    final focused =
        _focusedIndex == index &&
        active &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

    final ink = !widget.enabled || !tab.enabled
        ? theme.disabledInk
        : theme.primaryInk;

    return Semantics(
      button: true,
      selected: selected,
      enabled: active,
      label: tab.semanticLabel ?? tab.label,
      child: FocusableActionDetector(
        enabled: active,
        focusNode: _focusNodes[index],
        mouseCursor: active
            ? SystemMouseCursors.click
            : SystemMouseCursors.forbidden,
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _TabMoveIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowRight): _TabMoveIntent(1),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _selectIndex(index);
              return null;
            },
          ),
          _TabMoveIntent: CallbackAction<_TabMoveIntent>(
            onInvoke: (intent) {
              _stepSelection(intent.delta);
              return null;
            },
          ),
        },
        onShowFocusHighlight: (hasFocus) {
          setState(() => _focusedIndex = hasFocus ? index : null);
        },
        child: GestureDetector(
          key: _tabKeys[index],
          behavior: HitTestBehavior.opaque,
          onTap: active ? () => _selectIndex(index) : null,
          child: Container(
            height: height,
            padding: EdgeInsets.symmetric(
              horizontal: widget.size == GlassControlSize.sm ? 12 : 16,
            ),
            foregroundDecoration: focused
                ? BoxDecoration(
                    borderRadius: GlassRadii.pillRadius,
                    border: Border.all(color: theme.focusRingColor, width: 2),
                  )
                : null,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (tab.icon != null) ...[
                  Icon(tab.icon, size: 16, color: ink),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    tab.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ink,
                      fontSize: widget.size == GlassControlSize.sm
                          ? 12.5
                          : 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabMoveIntent extends Intent {
  const _TabMoveIntent(this.delta);
  final int delta;
}
