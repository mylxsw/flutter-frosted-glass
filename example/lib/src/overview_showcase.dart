import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

import 'component_catalog.dart';
import 'gallery_state.dart';

/// Default landing view presenting all 16 frosted glass components in a
/// responsive Bento grid over the active backdrop.
class OverviewShowcase extends StatelessWidget {
  const OverviewShowcase({super.key, required this.controller});

  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 960
            ? 3
            : width >= 580
            ? 2
            : 1;
        const gap = 14.0;
        final cardWidth =
            ((width - gap * (columns - 1)) / columns).clamp(220.0, 640.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassSurface(
                tier: GlassMaterialTier.regular,
                borderRadius: GlassRadii.lgRadius,
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Coastal Frost Studio',
                          style: TextStyle(
                            color: theme.primaryInk,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const GlassBadge(
                          label: '16 Components',
                          tone: GlassTone.accent,
                          showDot: true,
                          pulseDot: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bounded Flutter backdrop blur across six platforms. Select any specimen to inspect states, physics, and live Dart snippets.',
                      style: TextStyle(
                        color: theme.secondaryInk,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              BackdropGroup(
                child: Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final spec in kComponentCatalog)
                      SizedBox(
                        width: cardWidth,
                        child: GlassCard(
                          useBackdropGroup: true,
                          padding: const EdgeInsets.all(16),
                          onTap: () => controller.selectRoute(spec.id),
                          header: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  spec.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              GlassBadge(
                                label: spec.verb,
                                tone: GlassTone.accent,
                              ),
                            ],
                          ),
                          footer: Text(
                            spec.summary,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          child: SizedBox(
                            height: 74,
                            child: Center(
                              child: _MiniSpecimen(
                                spec: spec,
                                controller: controller,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniSpecimen extends StatelessWidget {
  const _MiniSpecimen({required this.spec, required this.controller});

  final ComponentSpec spec;
  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    return switch (spec.id) {
      'surface' => const GlassSurface(
        blurSigma: 12,
        borderRadius: GlassRadii.mdRadius,
        padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Text('Frosted Pane'),
      ),
      'card' => const GlassSurface(
        tier: GlassMaterialTier.subtle,
        blurSigma: 0,
        showShadow: false,
        borderRadius: GlassRadii.mdRadius,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.layers_rounded, size: 16),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Header · Body · Footer',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      'button' => GlassButton(
        size: GlassControlSize.sm,
        variant: GlassButtonVariant.tinted,
        leading: const Icon(Icons.auto_awesome_rounded, size: 15),
        onPressed: () => controller.selectRoute(spec.id),
        child: const Text('Press Me'),
      ),
      'action-button' => GlassActionButton(
        size: GlassControlSize.sm,
        state: GlassActionState.idle,
        idleLabel: 'Merge',
        onPressed: () => controller.selectRoute(spec.id),
      ),
      'button-group' => GlassButtonGroup(
        size: GlassControlSize.sm,
        items: [
          GlassButtonGroupItem(
            icon: Icons.format_align_left_rounded,
            selected: true,
            onPressed: () => controller.selectRoute(spec.id),
          ),
          GlassButtonGroupItem(
            icon: Icons.format_align_center_rounded,
            onPressed: () => controller.selectRoute(spec.id),
          ),
          GlassButtonGroupItem(
            icon: Icons.format_align_right_rounded,
            onPressed: () => controller.selectRoute(spec.id),
          ),
        ],
      ),
      'slide-to-confirm' => const IgnorePointer(
        child: SizedBox(
          width: 224,
          child: GlassSlideToConfirm(
            label: 'Slide to deploy',
          ),
        ),
      ),
      'segmented-tabs' => IgnorePointer(
        child: GlassSegmentedTabs(
          size: GlassControlSize.sm,
          selectedIndex: 0,
          onChanged: (_) {},
          tabs: const [
            GlassTabItem(label: 'Frost'),
            GlassTabItem(label: 'Motion'),
          ],
        ),
      ),
      'switch' => IgnorePointer(
        child: GlassSwitch(
          value: true,
          onChanged: (_) {},
          label: 'Active',
        ),
      ),
      'checkbox' => IgnorePointer(
        child: GlassCheckbox(
          value: true,
          onChanged: (_) {},
          label: 'Checked',
        ),
      ),
      'select' => const IgnorePointer(
        child: SizedBox(
          width: 190,
          child: GlassSelect<String>(
            value: 'coastal',
            onChanged: null,
            items: [
              GlassSelectItem(
                value: 'coastal',
                label: 'Coastal Mesh',
                leading: Icon(Icons.waves_rounded),
              ),
            ],
          ),
        ),
      ),
      'text-field' => const IgnorePointer(
        child: SizedBox(
          width: 200,
          child: GlassTextField(
            hintText: 'Search tokens…',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
      ),
      'slider' => IgnorePointer(
        child: SizedBox(
          width: 200,
          child: GlassSlider(
            value: 0.65,
            onChanged: (_) {},
          ),
        ),
      ),
      'badge' => const Wrap(
        spacing: 6,
        children: [
          GlassBadge(
            label: 'Live',
            tone: GlassTone.accent,
            showDot: true,
            pulseDot: true,
          ),
          GlassBadge(
            label: 'Verified',
            tone: GlassTone.success,
          ),
        ],
      ),
      'dialog' => const GlassSurface(
        tier: GlassMaterialTier.prominent,
        blurSigma: 12,
        showShadow: false,
        borderRadius: GlassRadii.mdRadius,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.open_in_new_rounded, size: 16),
            SizedBox(width: 8),
            Text('Modal Rise'),
          ],
        ),
      ),
      'sheet' => const GlassSurface(
        tier: GlassMaterialTier.prominent,
        blurSigma: 12,
        showShadow: false,
        borderRadius: GlassRadii.mdRadius,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.drag_handle_rounded, size: 16),
            SizedBox(width: 8),
            Text('Bottom & Side'),
          ],
        ),
      ),
      'toast' => const GlassBadge(
        label: 'Stacked Notifications',
        tone: GlassTone.info,
        leadingIcon: Icons.notifications_active_outlined,
      ),
      _ => const SizedBox.shrink(),
    };
  }
}
