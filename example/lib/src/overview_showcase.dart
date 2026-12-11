import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

import 'component_catalog.dart';
import 'gallery_state.dart';

/// Reference-faithful overview landing page combining a calm editorial hero
/// band (`Slide to explore`) with the independent 16-component directory grid.
class OverviewShowcase extends StatefulWidget {
  const OverviewShowcase({super.key, required this.controller});

  final GalleryController controller;

  @override
  State<OverviewShowcase> createState() => _OverviewShowcaseState();
}

class _OverviewShowcaseState extends State<OverviewShowcase> {
  final GlobalKey _directoryKey = GlobalKey();
  final GlassSlideController _heroSlideController = GlassSlideController();

  @override
  void dispose() {
    _heroSlideController.dispose();
    super.dispose();
  }

  void _scrollToDirectory() {
    final target = _directoryKey.currentContext;
    if (target == null) {
      return;
    }
    Scrollable.ensureVisible(
      target,
      duration: GlassTheme.of(context).reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      alignment: 0.04,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final isDark = theme.isDark;
    final isNeutral =
        widget.controller.backdrop == GalleryBackdropKind.studioNeutral;
    final surfaceBg = isNeutral
        ? (isDark ? const Color(0xFF0D0E10) : const Color(0xFFFFFFFF))
        : (isDark ? const Color(0xCC0D0E10) : const Color(0xCCFFFFFF));
    final stageBg = isNeutral
        ? (isDark ? const Color(0xFF121315) : const Color(0xFFECECEE))
        : (isDark ? const Color(0x99121315) : const Color(0x99ECECEE));
    final mutedBg = isDark ? const Color(0xFF131416) : const Color(0xFFF3F3F5);
    final borderColor =
        isDark ? const Color(0x13FFFFFF) : const Color(0x14000000);
    final arrowBg = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : Colors.black.withValues(alpha: 0.06);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isWide = width >= 780;
        final columns = width >= 780
            ? 3
            : width >= 520
            ? 2
            : 1;
        const gap = 16.0;
        final tileWidth =
            ((width - gap * (columns - 1)) / columns).clamp(220.0, 960.0);
        final narrowHighScale = width < 720 && textScale >= 1.4;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Band 1: Centered editorial hero band with generous breathing room
            // and operable Slide to explore entrypoint (spec §3.3).
            Padding(
              padding: EdgeInsets.fromLTRB(
                0,
                isWide ? 168 : 36,
                0,
                isWide ? 236 : 48,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 660),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        'Frosted glass for Flutter.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: theme.primaryInk,
                          fontSize: isWide
                              ? 54
                              : width >= 520
                              ? 42
                              : 34,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.8,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 500),
                        child: Text(
                          '16 pure-Flutter components built on bounded BackdropFilter across 6 platforms.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.secondaryInk,
                            fontSize: isWide ? 17 : 15,
                            height: 1.6,
                          ),
                        ),
                      ),
                      const SizedBox(height: 36),
                      SizedBox(
                        width: math.min(
                          narrowHighScale ? width : 292.0,
                          width,
                        ),
                        child: GlassSlideToConfirm(
                          controller: _heroSlideController,
                          size: narrowHighScale
                              ? GlassSlideSize.md
                              : GlassSlideSize.xl,
                          showFill: false,
                          shimmer: true,
                          label: 'Slide to explore',
                          confirmingLabel: 'Opening',
                          confirmedLabel: 'Directory',
                          onConfirmed: () async {
                            _scrollToDirectory();
                            await Future<void>.delayed(
                              const Duration(milliseconds: 900),
                            );
                            if (mounted) {
                              _heroSlideController.reset();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Band 2: Component Directory Grid (spec §3.3).
            Container(
              key: _directoryKey,
              padding: const EdgeInsets.only(top: 32, bottom: 24),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Component Directory',
                          style: TextStyle(
                            color: theme.primaryInk,
                            fontSize: 22,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.3,
                            height: 1.25,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: mutedBg,
                            borderRadius: GlassRadii.pillRadius,
                            border: Border.all(color: borderColor),
                          ),
                          child: Text(
                            '16 Components',
                            style: TextStyle(
                              color: theme.secondaryInk,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  BackdropGroup(
                    child: Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final spec in kComponentCatalog)
                          SizedBox(
                            width: tileWidth,
                            child: _OverviewTile(
                              spec: spec,
                              controller: widget.controller,
                              surfaceBg: surfaceBg,
                              stageBg: stageBg,
                              borderColor: borderColor,
                              arrowBg: arrowBg,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OverviewTile extends StatefulWidget {
  const _OverviewTile({
    required this.spec,
    required this.controller,
    required this.surfaceBg,
    required this.stageBg,
    required this.borderColor,
    required this.arrowBg,
  });

  final ComponentSpec spec;
  final GalleryController controller;
  final Color surfaceBg;
  final Color stageBg;
  final Color borderColor;
  final Color arrowBg;

  @override
  State<_OverviewTile> createState() => _OverviewTileState();
}

class _OverviewTileState extends State<_OverviewTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    return Semantics(
      button: true,
      label: 'Open ${widget.spec.name}',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: () => widget.controller.selectRoute(widget.spec.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: widget.surfaceBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _hovered
                    ? theme.primaryInk.withValues(alpha: 0.16)
                    : widget.borderColor,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 128,
                  decoration: BoxDecoration(
                    color: widget.stageBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: _MiniSpecimen(
                        spec: widget.spec,
                        controller: widget.controller,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 12, 4, 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.spec.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.primaryInk,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.35,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              widget.spec.summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: theme.secondaryInk,
                                fontSize: 13,
                                height: 1.38,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: widget.arrowBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: theme.primaryInk,
                        ),
                      ),
                    ],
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

class _MiniSpecimen extends StatelessWidget {
  const _MiniSpecimen({required this.spec, required this.controller});

  final ComponentSpec spec;
  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final isDark = theme.isDark;

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: _buildSpecimen(context, theme, isDark),
    );
  }

  Widget _buildSpecimen(BuildContext context, GlassThemeData theme, bool isDark) {
    return switch (spec.id) {
      'surface' => Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _colorPill(const Color(0xFF0A84FF)),
              const SizedBox(width: 8),
              _colorPill(const Color(0xFFFF6B3D)),
              const SizedBox(width: 8),
              _colorPill(const Color(0xFF30D158)),
            ],
          ),
          const GlassSurface(
            blurSigma: 14,
            borderRadius: GlassRadii.mdRadius,
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            child: Text(
              'Frosted Pane',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      'card' => Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _colorPill(const Color(0xFFFF375F)),
              const SizedBox(width: 8),
              _colorPill(const Color(0xFFFFD60A)),
              const SizedBox(width: 8),
              _colorPill(const Color(0xFFBF5AF2)),
            ],
          ),
          const SizedBox(
            width: 210,
            child: GlassCard(
              useBackdropGroup: true,
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '16°',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.6,
                    ),
                  ),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Cloudy · H:19°',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      'button' => GlassButton(
        size: GlassControlSize.md,
        variant: GlassButtonVariant.regular,
        leading: const Icon(Icons.play_arrow_rounded, size: 17),
        onPressed: () => controller.selectRoute(spec.id),
        child: const Text('Play'),
      ),
      'action-button' => GlassActionButton(
        size: GlassControlSize.sm,
        state: GlassActionState.idle,
        idleLabel: 'Deploy',
        onPressed: () => controller.selectRoute(spec.id),
      ),
      'button-group' => GlassButtonGroup(
        size: GlassControlSize.sm,
        items: [
          GlassButtonGroupItem(
            icon: Icons.arrow_back_rounded,
            onPressed: () => controller.selectRoute(spec.id),
          ),
          GlassButtonGroupItem(
            icon: Icons.archive_outlined,
            selected: true,
            onPressed: () => controller.selectRoute(spec.id),
          ),
          GlassButtonGroupItem(
            icon: Icons.flag_outlined,
            onPressed: () => controller.selectRoute(spec.id),
          ),
        ],
      ),
      'slide-to-confirm' => const IgnorePointer(
        child: SizedBox(
          width: 236,
          child: GlassSlideToConfirm(
            size: GlassSlideSize.md,
            showFill: false,
            shimmer: false,
            label: 'Slide to unplug',
          ),
        ),
      ),
      'segmented-tabs' => IgnorePointer(
        child: GlassSegmentedTabs(
          size: GlassControlSize.sm,
          selectedIndex: 1,
          onChanged: (_) {},
          tabs: const [
            GlassTabItem(label: 'Day'),
            GlassTabItem(label: 'Week'),
            GlassTabItem(label: 'Month'),
          ],
        ),
      ),
      'switch' => IgnorePointer(
        child: GlassSwitch(
          value: true,
          onChanged: (_) {},
          label: 'Notifications',
        ),
      ),
      'checkbox' => IgnorePointer(
        child: GlassCheckbox(
          value: true,
          onChanged: (_) {},
          label: 'Remember device',
        ),
      ),
      'select' => const IgnorePointer(
        child: SizedBox(
          width: 210,
          child: GlassSelect<String>(
            value: 'express',
            onChanged: null,
            items: [
              GlassSelectItem(
                value: 'express',
                label: 'Express',
                leading: Icon(Icons.bolt_rounded),
              ),
            ],
          ),
        ),
      ),
      'text-field' => const IgnorePointer(
        child: SizedBox(
          width: 220,
          child: GlassTextField(
            hintText: 'you@example.com',
            prefixIcon: Icon(Icons.mail_outline_rounded),
          ),
        ),
      ),
      'slider' => IgnorePointer(
        child: SizedBox(
          width: 210,
          child: GlassSlider(
            value: 0.40,
            onChanged: (_) {},
          ),
        ),
      ),
      'badge' => Wrap(
        spacing: 8,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: const BoxDecoration(
              color: Color(0xFFEA580C),
              borderRadius: GlassRadii.pillRadius,
            ),
            child: const Text(
              'New',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const GlassBadge(
            label: 'v0.1',
            tone: GlassTone.accent,
          ),
        ],
      ),
      'dialog' => GlassSurface(
        tier: GlassMaterialTier.prominent,
        blurSigma: 12,
        showShadow: false,
        borderRadius: GlassRadii.mdRadius,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit_outlined, size: 15, color: theme.primaryInk),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Rename Board',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
      'sheet' => GlassSurface(
        tier: GlassMaterialTier.prominent,
        blurSigma: 12,
        showShadow: false,
        borderRadius: GlassRadii.mdRadius,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.drag_handle_rounded, size: 16, color: theme.primaryInk),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Trailing & Bottom',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
      'toast' => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C1D20) : const Color(0xFFFFFFFF),
          borderRadius: GlassRadii.pillRadius,
          border: Border.all(
            color: isDark ? const Color(0x1FFFFFFF) : const Color(0x14000000),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none_rounded, size: 15, color: theme.accent),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Event created',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }

  Widget _colorPill(Color color) {
    return Container(
      width: 54,
      height: 28,
      decoration: BoxDecoration(
        color: color,
        borderRadius: GlassRadii.pillRadius,
      ),
    );
  }
}
