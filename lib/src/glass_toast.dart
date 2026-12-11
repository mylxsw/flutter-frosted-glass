import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'glass_button.dart';
import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';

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
  int _counter = 0;

  List<GlassToastEntry> get entries => List.unmodifiable(_entries);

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
    }
    if (duration > Duration.zero) {
      _timers[id] = Timer(duration, () => dismiss(id));
    }
    notifyListeners();
    return id;
  }

  /// Dismisses the toast identified by [id].
  void dismiss(String id) {
    _timers.remove(id)?.cancel();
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
    this.maxWidth = 380,
  });

  final String title;
  final String? message;
  final GlassTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;
  final Duration? duration;
  final double maxWidth;

  @override
  State<GlassToast> createState() => _GlassToastState();
}

class _GlassToastState extends State<GlassToast>
    with TickerProviderStateMixin {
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
      )..forward();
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
          tier: GlassMaterialTier.prominent,
          borderRadius: const BorderRadius.all(Radius.circular(20)),
          useBackdropGroup: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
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
                      )
                    else if (widget.onDismiss != null)
                      Semantics(
                        button: true,
                        label: 'Dismiss notification',
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          iconSize: 16,
                          color: theme.secondaryInk,
                          onPressed: widget.onDismiss,
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ),
                  ],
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
  String? _lastAnnouncedId;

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
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});
    final entries = widget.controller.entries;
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

  @override
  Widget build(BuildContext context) {
    final visible = widget.controller.entries.take(3).toList();
    final isWide = MediaQuery.sizeOf(context).width >= 720;
    final reduced = GlassTheme.of(context).reducedMotion;

    return Stack(
      children: [
        widget.child,
        if (visible.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: false,
              child: SafeArea(
                child: Align(
                  alignment: isWide
                      ? Alignment.topCenter
                      : Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      isWide ? 68 : 16,
                      16,
                      16,
                    ),
                    child: SizedBox(
                      width: 380,
                      height: 230,
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: isWide
                            ? Alignment.topCenter
                            : Alignment.bottomCenter,
                        children: [
                          for (var i = visible.length - 1; i >= 0; i--)
                            _buildStackedToast(
                              visible[i],
                              index: i,
                              isWide: isWide,
                              reduced: reduced,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStackedToast(
    GlassToastEntry entry, {
    required int index,
    required bool isWide,
    required bool reduced,
  }) {
    final scale = switch (index) {
      0 => 1.0,
      1 => 0.95,
      _ => 0.90,
    };
    final offsetY = (isWide ? 1 : -1) * index * 18.0;

    return AnimatedPositioned(
      key: ValueKey(entry.id),
      duration: reduced
          ? GlassMotion.reducedDuration
          : const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      top: isWide ? offsetY : null,
      bottom: isWide ? null : -offsetY,
      left: 0,
      right: 0,
      child: AnimatedScale(
        scale: scale,
        duration: reduced
            ? GlassMotion.reducedDuration
            : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        child: GlassToast(
          title: entry.title,
          message: entry.message,
          tone: entry.tone,
          actionLabel: entry.actionLabel,
          onAction: entry.onAction,
          duration: entry.duration,
          onDismiss: () => widget.controller.dismiss(entry.id),
        ),
      ),
    );
  }
}
