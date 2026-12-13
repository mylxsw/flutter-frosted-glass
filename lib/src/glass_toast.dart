import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import 'glass_button.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// Data entry managed by [GlassToastController].
@immutable
class GlassToastEntry {
  const GlassToastEntry({
    required this.id,
    required this.title,
    this.message,
    this.tone = GlassTone.info,
    this.actionLabel,
    this.onAction,
    this.duration = const Duration(seconds: 4),
  });

  final String id;
  final String title;
  final String? message;
  final GlassTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Duration duration;
}

/// Controller for managing stacked frosted-glass toast notifications.
class GlassToastController extends ChangeNotifier {
  final List<GlassToastEntry> _entries = [];
  final Map<String, Timer> _timers = {};
  final Map<String, Duration> _remaining = {};
  final Map<String, DateTime> _startedAt = {};
  int _counter = 0;
  bool _paused = false;

  List<GlassToastEntry> get entries => List.unmodifiable(_entries);

  /// Whether auto-dismiss countdown timers are currently paused.
  bool get isPaused => _paused;

  void _startTimer(String id, Duration duration) {
    _timers.remove(id)?.cancel();
    _startedAt[id] = DateTime.now();
    _timers[id] = Timer(duration, () => dismiss(id));
  }

  /// Enqueues a toast notification and returns its unique ID.
  String show({
    required String title,
    String? message,
    GlassTone tone = GlassTone.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    final id = 'toast_${++_counter}';
    final entry = GlassToastEntry(
      id: id,
      title: title,
      message: message,
      tone: tone,
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
    _entries.insert(0, entry);
    if (_entries.length > 6) {
      final removed = _entries.removeLast();
      _timers.remove(removed.id)?.cancel();
      _remaining.remove(removed.id);
      _startedAt.remove(removed.id);
    }
    if (duration > Duration.zero) {
      _remaining[id] = duration;
      if (!_paused) {
        _startTimer(id, duration);
      }
    }
    notifyListeners();
    return id;
  }

  /// Pauses auto-dismiss countdown timers for all active toasts.
  void pause() {
    if (_paused) {
      return;
    }
    _paused = true;
    final now = DateTime.now();
    for (final entry in _entries) {
      _timers.remove(entry.id)?.cancel();
      final started = _startedAt.remove(entry.id);
      final rem = _remaining[entry.id];
      if (rem != null && started != null) {
        final left = rem - now.difference(started);
        _remaining[entry.id] = left > const Duration(milliseconds: 800)
            ? left
            : const Duration(milliseconds: 800);
      }
    }
    notifyListeners();
  }

  /// Resumes auto-dismiss countdown timers after a prior [pause].
  void resume() {
    if (!_paused) {
      return;
    }
    _paused = false;
    for (final entry in _entries) {
      final left = _remaining[entry.id];
      if (left != null && left > Duration.zero) {
        _startTimer(entry.id, left);
      }
    }
    notifyListeners();
  }

  /// Dismisses the toast identified by [id].
  void dismiss(String id) {
    _timers.remove(id)?.cancel();
    _remaining.remove(id);
    _startedAt.remove(id);
    final before = _entries.length;
    _entries.removeWhere((e) => e.id == id);
    if (_entries.length != before) {
      notifyListeners();
    }
  }

  /// Dismisses all active toasts.
  void clear() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _remaining.clear();
    _startedAt.clear();
    if (_entries.isNotEmpty) {
      _entries.clear();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    _remaining.clear();
    _startedAt.clear();
    super.dispose();
  }
}

/// A compact prominent frosted-glass toast pill/card with tone icon, optional
/// compact action button, and subtle auto-dismiss hairline progress bar.
class GlassToast extends StatefulWidget {
  const GlassToast({
    super.key,
    required this.title,
    this.message,
    this.tone = GlassTone.info,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
    this.duration,
    this.paused = false,
    this.showContent = true,
    this.maxWidth = 380,
  });

  final String title;
  final String? message;
  final GlassTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;
  final Duration? duration;
  final bool paused;
  final bool showContent;
  final double maxWidth;

  @override
  State<GlassToast> createState() => _GlassToastState();
}

class _GlassToastState extends State<GlassToast> with TickerProviderStateMixin {
  AnimationController? _progressController;
  late final AnimationController _swipeController;
  double _swipeDx = 0;

  @override
  void initState() {
    super.initState();
    _swipeController = AnimationController.unbounded(vsync: this, value: 0);
    _swipeController.addListener(() {
      if (mounted) {
        setState(() => _swipeDx = _swipeController.value);
      }
    });
    if (widget.duration != null && widget.duration! > Duration.zero) {
      _progressController = AnimationController(
        vsync: this,
        duration: widget.duration,
      );
      if (!widget.paused) {
        _progressController!.forward();
      }
    }
  }

  @override
  void didUpdateWidget(GlassToast oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.paused != oldWidget.paused && _progressController != null) {
      if (widget.paused) {
        _progressController!.stop();
      } else if (_progressController!.status != AnimationStatus.completed) {
        _progressController!.forward();
      }
    }
  }

  @override
  void dispose() {
    _progressController?.dispose();
    _swipeController.dispose();
    super.dispose();
  }

  IconData _toneIcon(GlassTone tone) {
    return switch (tone) {
      GlassTone.neutral => Icons.notifications_none_rounded,
      GlassTone.accent => Icons.auto_awesome_rounded,
      GlassTone.success => Icons.check_rounded,
      GlassTone.warning => Icons.warning_amber_rounded,
      GlassTone.danger => Icons.error_outline_rounded,
      GlassTone.info => Icons.info_outline_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final toneColor = theme.toneColor(widget.tone);

    final content = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: Material(
        type: MaterialType.transparency,
        child: GlassSurface(
          lensDepth: .85,
          tier: GlassMaterialTier.prominent,
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          useBackdropGroup: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Visibility(
                  visible: widget.showContent,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: toneColor.withValues(alpha: 0.18),
                        ),
                        child: Icon(
                          _toneIcon(widget.tone),
                          size: 16,
                          color: toneColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.primaryInk,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (widget.message != null &&
                                widget.message!.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.message!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: theme.secondaryInk,
                                  fontSize: 12.5,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (widget.actionLabel != null && widget.onAction != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: GlassButton(
                            size: GlassControlSize.sm,
                            variant: GlassButtonVariant.tinted,
                            onPressed: widget.onAction,
                            child: Text(widget.actionLabel!),
                          ),
                        ),
                      if (widget.onDismiss != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: MergeSemantics(
                            child: Semantics(
                              label: 'Dismiss notification',
                              child: IconButton(
                                visualDensity: VisualDensity.compact,
                                iconSize: 16,
                                color: theme.secondaryInk,
                                tooltip: 'Dismiss',
                                onPressed: widget.onDismiss,
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_progressController != null)
                AnimatedBuilder(
                  animation: _progressController!,
                  builder: (context, _) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: (1.0 - _progressController!.value).clamp(
                          0.0,
                          1.0,
                        ),
                        child: Container(
                          height: 2,
                          color: toneColor.withValues(alpha: 0.72),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );

    if (widget.onDismiss == null) {
      return Semantics(liveRegion: true, child: content);
    }

    return Semantics(
      liveRegion: true,
      child: GestureDetector(
        onHorizontalDragUpdate: (d) {
          _swipeController.stop();
          _swipeController.value = _swipeDx + d.delta.dx;
        },
        onHorizontalDragEnd: (d) {
          if (_swipeDx.abs() > 80 ||
              d.velocity.pixelsPerSecond.dx.abs() > 500) {
            widget.onDismiss?.call();
          } else {
            GlassMotion.animateSpring(
              _swipeController,
              target: 0,
              spring: GlassMotion.rubberBand,
              reducedMotion: theme.reducedMotion,
            );
          }
        },
        child: Transform.translate(offset: Offset(_swipeDx, 0), child: content),
      ),
    );
  }
}

/// Overlay host rendering stacked [GlassToast] items managed by [controller].
class GlassToastOverlay extends StatefulWidget {
  const GlassToastOverlay({
    super.key,
    required this.controller,
    required this.child,
  });

  final GlassToastController controller;
  final Widget child;

  @override
  State<GlassToastOverlay> createState() => _GlassToastOverlayState();
}

class _GlassToastOverlayState extends State<GlassToastOverlay> {
  final FocusNode _overlayFocusNode = FocusNode(
    debugLabel: 'GlassToastOverlay',
  );
  FocusNode? _previousFocusNode;
  String? _lastAnnouncedId;
  bool _expanded = false;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(GlassToastOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
      _syncPauseState();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _overlayFocusNode.dispose();
    super.dispose();
  }

  void _syncPauseState() {
    final shouldPause =
        (_expanded || _hovered) && widget.controller.entries.isNotEmpty;
    if (shouldPause && !widget.controller.isPaused) {
      widget.controller.pause();
    } else if (!shouldPause && widget.controller.isPaused) {
      widget.controller.resume();
    }
  }

  void _restorePreviousFocus() {
    final prev = _previousFocusNode;
    _previousFocusNode = null;
    if (prev != null && prev.canRequestFocus) {
      prev.requestFocus();
    }
  }

  void _setExpanded(bool value) {
    if (_expanded == value) {
      return;
    }
    if (value) {
      final currentFocus = FocusManager.instance.primaryFocus;
      if (currentFocus != null &&
          currentFocus != _overlayFocusNode &&
          !_overlayFocusNode.descendants.contains(currentFocus)) {
        _previousFocusNode = currentFocus;
      }
      setState(() => _expanded = true);
      if (!_overlayFocusNode.hasFocus) {
        _overlayFocusNode.requestFocus();
      }
    } else {
      setState(() => _expanded = false);
      _restorePreviousFocus();
    }
    _syncPauseState();
  }

  void _setHovered(bool value) {
    if (_hovered == value) {
      return;
    }
    setState(() => _hovered = value);
    _syncPauseState();
  }

  void _onChanged() {
    if (!mounted) {
      return;
    }
    final entries = widget.controller.entries;
    final shouldRestore =
        (entries.isEmpty && _overlayFocusNode.hasFocus) ||
        (_expanded && entries.length <= 1);
    if (_expanded && entries.length <= 1) {
      _expanded = false;
    }
    _syncPauseState();
    setState(() {});
    if (shouldRestore) {
      _restorePreviousFocus();
    } else if (_expanded) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _expanded && !_overlayFocusNode.hasFocus) {
          _overlayFocusNode.requestFocus();
        }
      });
    }
    if (entries.isNotEmpty && entries.first.id != _lastAnnouncedId) {
      _lastAnnouncedId = entries.first.id;
      final text = entries.first.message != null
          ? '${entries.first.title}: ${entries.first.message}'
          : entries.first.title;
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          text,
          Directionality.of(context),
        ),
      );
    }
  }

  Widget _buildHeaderBar(int count, GlassThemeData theme) {
    return Material(
      type: MaterialType.transparency,
      child: GlassSurface(
        lensDepth: .85,
        tier: GlassMaterialTier.subtle,
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '$count notifications',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.secondaryInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            GlassButton(
              size: GlassControlSize.sm,
              variant: GlassButtonVariant.subtle,
              onPressed: () => _setExpanded(!_expanded),
              child: Text(_expanded ? 'Show less' : 'Show all ($count)'),
            ),
            const SizedBox(width: 6),
            GlassButton(
              size: GlassControlSize.sm,
              variant: GlassButtonVariant.subtle,
              onPressed: widget.controller.clear,
              child: const Text('Clear'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.controller.entries;
    final media = MediaQuery.of(context);
    final reduced = GlassTheme.of(context).reducedMotion;
    final theme = GlassTheme.of(context);
    final paused = _expanded || _hovered;
    final visibleCollapsed = entries.take(3).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final availW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : media.size.width;
        final availH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : media.size.height;
        final isWide = availW >= 720;
        final cardWidth = math.min(380.0, math.max(260.0, availW - 32.0));

        return Stack(
          children: [
            widget.child,
            if (entries.isNotEmpty)
              Positioned(
                right: isWide ? 20.0 + media.padding.right : null,
                bottom: (isWide ? 20.0 : 16.0) + media.padding.bottom,
                left: isWide ? null : (availW - cardWidth) / 2.0,
                width: cardWidth,
                child: Shortcuts(
                  shortcuts: const <ShortcutActivator, Intent>{
                    SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
                  },
                  child: Actions(
                    actions: <Type, Action<Intent>>{
                      DismissIntent: CallbackAction<DismissIntent>(
                        onInvoke: (_) {
                          if (_expanded) {
                            _setExpanded(false);
                          } else if (entries.isNotEmpty) {
                            widget.controller.dismiss(entries.first.id);
                          }
                          return null;
                        },
                      ),
                    },
                    child: Focus(
                      focusNode: _overlayFocusNode,
                      child: MouseRegion(
                        onEnter: (_) => _setHovered(true),
                        onExit: (_) => _setHovered(false),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (entries.length >= 2) ...[
                              _buildHeaderBar(entries.length, theme),
                              const SizedBox(height: 8),
                            ],
                            if (_expanded)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight: math.max(160.0, availH - 170.0),
                                ),
                                child: SingleChildScrollView(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (
                                        var i = 0;
                                        i < entries.length;
                                        i++
                                      ) ...[
                                        if (i > 0) const SizedBox(height: 10),
                                        KeyedSubtree(
                                          key: ValueKey(
                                            'expanded_${entries[i].id}',
                                          ),
                                          child: GlassToast(
                                            title: entries[i].title,
                                            message: entries[i].message,
                                            tone: entries[i].tone,
                                            actionLabel: entries[i].actionLabel,
                                            onAction: entries[i].onAction,
                                            duration: entries[i].duration,
                                            paused: paused,
                                            maxWidth: cardWidth,
                                            onDismiss: () => widget.controller
                                                .dismiss(entries[i].id),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              )
                            else
                              Padding(
                                padding: EdgeInsets.only(
                                  bottom: visibleCollapsed.length <= 1
                                      ? 0.0
                                      : (visibleCollapsed.length - 1) * 10.0,
                                ),
                                child: MouseRegion(
                                  cursor: entries.length >= 2
                                      ? SystemMouseCursors.click
                                      : MouseCursor.defer,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.translucent,
                                    onTap: entries.length >= 2
                                        ? () => _setExpanded(true)
                                        : null,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        for (
                                          var i = visibleCollapsed.length - 1;
                                          i >= 0;
                                          i--
                                        )
                                          _buildStackedToast(
                                            visibleCollapsed[i],
                                            index: i,
                                            reduced: reduced,
                                            paused: paused,
                                            maxWidth: cardWidth,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildStackedToast(
    GlassToastEntry entry, {
    required int index,
    required bool reduced,
    required bool paused,
    required double maxWidth,
  }) {
    final double offsetY = 10.0 * index;
    final double scale = 1.0 - (0.04 * index);

    final toast = GlassToast(
      title: entry.title,
      message: entry.message,
      tone: entry.tone,
      actionLabel: entry.actionLabel,
      onAction: entry.onAction,
      duration: entry.duration,
      paused: paused,
      showContent: index == 0,
      maxWidth: maxWidth,
      onDismiss: () => widget.controller.dismiss(entry.id),
    );

    final Widget transformed = AnimatedContainer(
      key: ValueKey(entry.id),
      duration: reduced
          ? GlassMotion.reducedDuration
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: Matrix4.diagonal3Values(scale, scale, 1.0)
        ..setTranslationRaw(0.0, offsetY, 0.0),
      transformAlignment: Alignment.topCenter,
      child: IgnorePointer(
        ignoring: index > 0,
        child: reduced || !LiquidBackdrop.present(context) || index > 0
            ? toast
            : TweenAnimationBuilder<double>(
                tween: Tween(begin: 24, end: 0),
                curve: Curves.easeOutCubic,
                duration: const Duration(milliseconds: 260),
                builder: (context, dy, child) =>
                    Transform.translate(offset: Offset(0, dy), child: child),
                child: toast,
              ),
      ),
    );

    if (index == 0) {
      return transformed;
    }
    return Positioned(left: 0, right: 0, top: 0, child: transformed);
  }
}
