import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

import 'gallery_state.dart';

/// Specification and builders for one gallery component entry.
class ComponentSpec {
  const ComponentSpec({
    required this.id,
    required this.name,
    required this.category,
    required this.verb,
    required this.summary,
    required this.buildLivePreview,
    required this.buildStatesMatrix,
    required this.buildInspector,
    required this.buildSnippet,
  });

  final String id;
  final String name;
  final ComponentCategory category;
  final String verb;
  final String summary;
  final Widget Function(BuildContext context, GalleryController controller)
  buildLivePreview;
  final Widget Function(BuildContext context, GalleryController controller)
  buildStatesMatrix;
  final List<Widget> Function(
    BuildContext context,
    GalleryController controller,
  )
  buildInspector;
  final String Function(InspectorState state) buildSnippet;
}

bool _usesLiquid(BuildContext context, GalleryController controller) =>
    LiquidBackdrop.present(context) &&
    controller.refraction &&
    !GlassTheme.of(context).highContrast;

/// All 16 public visual components exported by `package:frosted_glass`.
final List<ComponentSpec> kComponentCatalog = [
  // 1. GlassSurface
  ComponentSpec(
    id: 'surface',
    name: 'GlassSurface',
    category: ComponentCategory.surfaces,
    verb: 'Lens',
    summary:
        'Drag the glass to see the lines bend beneath the text.',
    buildLivePreview: (context, controller) =>
        _DraggableSurfaceStage(controller: controller, isCard: false),
    buildStatesMatrix: (context, controller) => _StateGrid(
      children: [
        for (final tier in GlassMaterialTier.values)
          _StateSpecimen(
            label: tier.name.toUpperCase(),
            child: GlassSurface(
              tier: tier,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              child: Text(
                '${tier.name} tier',
                style: TextStyle(
                  color: tier == GlassMaterialTier.tinted && !_usesLiquid(context, controller)
                      ? GlassTheme.of(context).onAccent
                      : GlassTheme.of(context).primaryInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        _StateSpecimen(
          label: 'FALLBACK BLUR = 0',
          child: GlassSurface(
            blurSigma: 0,
            useBackdropGroup: false,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'No BackdropFilter',
              style: TextStyle(
                color: GlassTheme.of(context).primaryInk,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      _TierSelector(controller: controller),
      _BlurSlider(controller: controller),
      _RadiusSlider(controller: controller),
      _InspectorToggle(
        label: 'Specular Rim',
        value: controller.inspector.showSpecularRim,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.showSpecularRim = v),
      ),
      _InspectorToggle(
        label: 'Drag Surface',
        value: controller.inspector.dragSurface,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.dragSurface = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassSurface(
  tier: GlassMaterialTier.${s.tier.name},
  blurSigma: ${s.blurSigma.round()}, // Frosted fallback only
  borderRadius: BorderRadius.circular(${s.borderRadius.round()}),
  showSpecularRim: ${s.showSpecularRim},
  padding: const EdgeInsets.all(20),
  child: const Text('Glass pane'),
)''',
  ),

  // 2. GlassCard
  ComponentSpec(
    id: 'card',
    name: 'GlassCard',
    category: ComponentCategory.surfaces,
    verb: 'Hold',
    summary:
        'Structured glass card with header/footer slots, hover sheen, and spring lift.',
    buildLivePreview: (context, controller) =>
        _DraggableSurfaceStage(controller: controller, isCard: true),
    buildStatesMatrix: (context, controller) => _StateGrid(
      children: [
        const _StateSpecimen(
          label: 'STATIC',
          child: GlassCard(
            padding: EdgeInsets.all(14),
            child: Text('Static pane'),
          ),
        ),
        _StateSpecimen(
          label: 'INTERACTIVE',
          child: GlassCard(
            padding: const EdgeInsets.all(14),
            onTap: () => controller.toastController.show(
              title: 'Card tapped',
              tone: GlassTone.info,
            ),
            child: const Text('Tap or hover'),
          ),
        ),
        _StateSpecimen(
          label: 'SELECTED',
          child: GlassCard(
            padding: const EdgeInsets.all(14),
            selected: true,
            onTap: () {},
            child: const Text('Selected rim'),
          ),
        ),
        const _StateSpecimen(
          label: 'DISABLED',
          child: GlassCard(
            padding: EdgeInsets.all(14),
            enabled: false,
            child: Text('Disabled'),
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      _TierSelector(controller: controller),
      _BlurSlider(controller: controller),
      _RadiusSlider(controller: controller),
      _InspectorToggle(
        label: 'Interactive',
        value: controller.inspector.interactive,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.interactive = v),
      ),
      _InspectorToggle(
        label: 'Selected',
        value: controller.inspector.selected,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.selected = v),
      ),
      _InspectorToggle(
        label: 'Drag Surface',
        value: controller.inspector.dragSurface,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.dragSurface = v),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassCard(
  tier: GlassMaterialTier.${s.tier.name},
  blurSigma: ${s.blurSigma.round()}, // Frosted fallback only
  borderRadius: BorderRadius.circular(${s.borderRadius.round()}),
  selected: ${s.selected},
  enabled: ${!s.disabled},
  header: const Text('Telemetry'),
  footer: const Text('Updated just now'),
  onTap: ${s.interactive ? '() {}' : 'null'},
  child: const Text('Sharp text over glass.'),
)''',
  ),

  // 3. GlassButton
  ComponentSpec(
    id: 'button',
    name: 'GlassButton',
    category: ComponentCategory.actions,
    verb: 'Press',
    summary:
        'Tactile glass button with pointer hover sheen, snappy compression, and full keyboard support.',
    buildLivePreview: (context, controller) =>
        _ButtonDemo(controller: controller),
    buildStatesMatrix: (context, controller) => _StateGrid(
      children: [
        _StateSpecimen(
          label: 'REGULAR (CLEAR)',
          child: GlassButton(
            variant: GlassButtonVariant.regular,
            leading: const Icon(Icons.play_arrow_rounded, size: 18),
            onPressed: () {},
            child: const Text('Play'),
          ),
        ),
        _StateSpecimen(
          label: 'TINTED (#3291FF)',
          child: GlassButton(
            variant: GlassButtonVariant.tinted,
            onPressed: () {},
            child: const Text('Continue'),
          ),
        ),
        _StateSpecimen(
          label: 'SUBTLE',
          child: GlassButton(
            variant: GlassButtonVariant.subtle,
            onPressed: () {},
            child: const Text('Cancel'),
          ),
        ),
        const _StateSpecimen(
          label: 'DISABLED',
          child: GlassButton(
            variant: GlassButtonVariant.regular,
            onPressed: null,
            child: Text('Disabled'),
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      _VariantSelector(controller: controller),
      _SizeSelector(controller: controller),
      _InspectorToggle(
        label: 'Leading Icon',
        value: controller.inspector.showLeadingIcon,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.showLeadingIcon = v,
        ),
      ),
      _InspectorToggle(
        label: 'Full Width',
        value: controller.inspector.expanded,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.expanded = v),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassButton(
  variant: GlassButtonVariant.${s.buttonVariant.name},
  size: GlassControlSize.${s.controlSize.name},
  expanded: ${s.expanded},
  ${s.showLeadingIcon ? 'leading: const Icon(Icons.auto_awesome_rounded, size: 18),' : '// leading: null,'}
  onPressed: ${s.disabled ? 'null' : '() {}'},
  child: const Text('Deploy Glass'),
)''',
  ),

  // 4. GlassActionButton
  ComponentSpec(
    id: 'action-button',
    name: 'GlassActionButton',
    category: ComponentCategory.actions,
    verb: 'Merge',
    summary:
        'Async morphing CTA whose droplet pill merges into a busy spinner and blocks re-entry.',
    buildLivePreview: (context, controller) =>
        _ActionButtonDemo(controller: controller),
    buildStatesMatrix: (context, controller) => _StateGrid(
      children: [
        for (final st in GlassActionState.values)
          _StateSpecimen(
            label: st.name.toUpperCase(),
            child: GlassActionButton(
              state: st,
              idleLabel: 'Publish',
              busyLabel: 'Publishing…',
              successLabel: 'Published',
              errorLabel: 'Failed · Retry',
              onPressed: () {},
            ),
          ),
        const _StateSpecimen(
          label: 'DISABLED',
          child: GlassActionButton(
            state: GlassActionState.idle,
            enabled: false,
            idleLabel: 'Disabled',
            onPressed: null,
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      _SizeSelector(controller: controller),
      _InspectorToggle(
        label: 'Simulated Success',
        value: controller.inspector.actionOutcomeSuccess,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.actionOutcomeSuccess = v,
        ),
      ),
      _InspectorChoice<GlassActionState?>(
        label: 'Forced State',
        value: controller.inspector.forcedActionState,
        options: const [
          (null, 'Live'),
          (GlassActionState.idle, 'Idle'),
          (GlassActionState.busy, 'Busy'),
          (GlassActionState.success, 'Success'),
          (GlassActionState.error, 'Error'),
        ],
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.forcedActionState = v,
        ),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassActionButton(
  state: GlassActionState.${(s.forcedActionState ?? GlassActionState.idle).name},
  size: GlassControlSize.${s.controlSize.name},
  enabled: ${!s.disabled},
  idleLabel: 'Publish Build',
  busyLabel: 'Publishing…',
  successLabel: 'Published ✓',
  errorLabel: 'Retry',
  onPressed: ${s.disabled ? 'null' : '() {}'},
)''',
  ),

  // 5. GlassButtonGroup
  ComponentSpec(
    id: 'button-group',
    name: 'GlassButtonGroup',
    category: ComponentCategory.actions,
    verb: 'Share',
    summary:
        'Unified continuous glass toolbar sharing hairline dividers, hover sheen, and roving arrow focus.',
    buildLivePreview: (context, controller) =>
        _ButtonGroupDemo(controller: controller),
    buildStatesMatrix: (context, controller) => _StateGrid(
      children: [
        _StateSpecimen(
          label: 'HORIZONTAL',
          child: GlassButtonGroup(
            items: [
              GlassButtonGroupItem(
                icon: Icons.tune_rounded,
                label: 'Tune',
                selected: true,
                onPressed: () {},
              ),
              GlassButtonGroupItem(
                icon: Icons.layers_outlined,
                label: 'Layers',
                onPressed: () {},
              ),
              const GlassButtonGroupItem(
                icon: Icons.lock_outline_rounded,
                label: 'Locked',
                enabled: false,
              ),
            ],
          ),
        ),
        _StateSpecimen(
          label: 'VERTICAL',
          child: GlassButtonGroup(
            axis: Axis.vertical,
            size: GlassControlSize.sm,
            items: [
              GlassButtonGroupItem(
                icon: Icons.wb_sunny_outlined,
                label: 'Light',
                selected: true,
                onPressed: () {},
              ),
              GlassButtonGroupItem(
                icon: Icons.nights_stay_outlined,
                label: 'Dark',
                onPressed: () {},
              ),
            ],
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      _SizeSelector(controller: controller),
      _InspectorToggle(
        label: 'Vertical Axis',
        value: controller.inspector.groupVertical,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.groupVertical = v,
        ),
      ),
      _InspectorToggle(
        label: 'Icon Only',
        value: controller.inspector.groupIconOnly,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.groupIconOnly = v,
        ),
      ),
      _InspectorToggle(
        label: 'Disabled Item',
        value: controller.inspector.groupDisabledItem,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.groupDisabledItem = v,
        ),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassButtonGroup(
  axis: Axis.${s.groupVertical ? 'vertical' : 'horizontal'},
  size: GlassControlSize.${s.controlSize.name},
  items: [
    GlassButtonGroupItem(
      icon: Icons.auto_fix_high_rounded,
      ${s.groupIconOnly ? '' : "label: 'Align',"}
      selected: true,
      onPressed: () {},
    ),
    GlassButtonGroupItem(
      icon: Icons.layers_rounded,
      ${s.groupIconOnly ? '' : "label: 'Stack',"}
      onPressed: () {},
    ),
    GlassButtonGroupItem(
      icon: Icons.share_rounded,
      ${s.groupIconOnly ? '' : "label: 'Share',"}
      enabled: ${!s.groupDisabledItem},
      onPressed: () {},
    ),
  ],
)''',
  ),

  // 6. GlassSlideToConfirm
  ComponentSpec(
    id: 'slide-to-confirm',
    name: 'GlassSlideToConfirm',
    category: ComponentCategory.actions,
    verb: 'Drag',
    summary:
        'Optical glass slide track with coupled spring physics, membrane bulge, lagging neck fill, and contracted confirmation ring.',
    buildLivePreview: (context, controller) =>
        _SlideToConfirmDemo(controller: controller),
    buildStatesMatrix: (context, controller) {
      final theme = GlassTheme.of(context);
      return _StateGrid(
        children: [
          _StateSpecimen(
            label: 'IDLE',
            child: SizedBox(
              width: 248,
              child: GlassSlideToConfirm(
                shimmer: false,
                showFill: false,
                label: 'Slide to unplug',
                onConfirmed: () {},
              ),
            ),
          ),
          const _StateSpecimen(
            label: 'CONFIRMING',
            child: SizedBox(
              width: 248,
              child: GlassSlideToConfirm(
                shimmer: false,
                label: 'Slide to unplug',
                confirmingLabel: 'Unlocking',
                state: GlassSlideState.confirming,
              ),
            ),
          ),
          const _StateSpecimen(
            label: 'CONFIRMED',
            child: SizedBox(
              width: 248,
              child: GlassSlideToConfirm(
                shimmer: false,
                label: 'Slide to unplug',
                confirmedLabel: 'Unplugged',
                state: GlassSlideState.confirmed,
              ),
            ),
          ),
          const _StateSpecimen(
            label: 'DISABLED',
            child: SizedBox(
              width: 248,
              child: GlassSlideToConfirm(
                shimmer: false,
                label: 'Disabled track',
                enabled: false,
              ),
            ),
          ),
          _StateSpecimen(
            label: 'HIGH CONTRAST',
            child: GlassTheme(
              data: theme.copyWith(highContrast: true),
              child: SizedBox(
                width: 248,
                child: GlassSlideToConfirm(
                  shimmer: false,
                  showFill: false,
                  label: 'Slide to unplug',
                  onConfirmed: () {},
                ),
              ),
            ),
          ),
        ],
      );
    },
    buildInspector: (context, controller) => [
      _InspectorChoice<GlassSlideSize>(
        label: 'Size',
        value: controller.inspector.slideSize,
        options: const [
          (GlassSlideSize.sm, 'SM'),
          (GlassSlideSize.md, 'MD'),
          (GlassSlideSize.lg, 'LG'),
          (GlassSlideSize.xl, 'XL'),
        ],
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.slideSize = v),
      ),
      _InspectorToggle(
        label: 'Trailing Fill',
        value: controller.inspector.slideShowFill,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.slideShowFill = v,
        ),
      ),
      _InspectorToggle(
        label: 'Ambient Rim Tint',
        value: controller.inspector.slideAmbientTint,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.slideAmbientTint = v,
        ),
      ),
      _InspectorToggle(
        label: 'Idle Shimmer',
        value: controller.inspector.slideShimmer,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.slideShimmer = v,
        ),
      ),
      _InspectorToggle(
        label: 'Async Delay (1.1s)',
        value: controller.inspector.slideAsyncDelay,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.slideAsyncDelay = v,
        ),
      ),
      _InspectorToggle(
        label: 'Simulate Error',
        value: controller.inspector.slideSimulateError,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.slideSimulateError = v,
        ),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: GlassButton(
          size: GlassControlSize.sm,
          variant: GlassButtonVariant.subtle,
          expanded: true,
          leading: const Icon(Icons.refresh_rounded, size: 16),
          onPressed: controller.slideController.reset,
          child: const Text('Reset Slider'),
        ),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassSlideToConfirm(
  size: GlassSlideSize.${s.slideSize.name},
  showFill: ${s.slideShowFill},
  shimmer: ${s.slideShimmer},
  ${s.slideAmbientTint ? 'ambientTintColor: const Color(0xFFFF6B00),' : '// ambientTintColor: null,'}
  label: '${s.slideShowFill ? 'Slide to release' : 'Slide to unplug'}',
  confirmingLabel: 'Unlocking',
  confirmedLabel: 'Unplugged',
  errorLabel: 'Retry unplug',
  enabled: ${!s.disabled},
  onConfirmed: () async {
    ${s.slideAsyncDelay ? 'await Future<void>.delayed(const Duration(milliseconds: 1100));' : '// Perform confirmation work'}
  },
)''',
  ),

  // 7. GlassSegmentedTabs
  ComponentSpec(
    id: 'segmented-tabs',
    name: 'GlassSegmentedTabs',
    category: ComponentCategory.selection,
    verb: 'Travel',
    summary:
        'Spring-driven floating glass lens supporting tap, drag-scrubbing, and keyboard arrows.',
    buildLivePreview: (context, controller) =>
        _SegmentedTabsDemo(controller: controller),
    buildStatesMatrix: (context, controller) {
      int twoIdx = 0;
      int threeIdx = 1;
      return StatefulBuilder(
        builder: (context, setState) => _StateGrid(
          children: [
            _StateSpecimen(
              label: '2 SEGMENTS',
              child: GlassSegmentedTabs(
                selectedIndex: twoIdx,
                onChanged: (v) => setState(() => twoIdx = v),
                tabs: const [
                  GlassTabItem(label: 'Preview'),
                  GlassTabItem(label: 'Specs'),
                ],
              ),
            ),
            _StateSpecimen(
              label: '3 SEGMENTS + ICONS',
              child: GlassSegmentedTabs(
                size: GlassControlSize.sm,
                selectedIndex: threeIdx,
                onChanged: (v) => setState(() => threeIdx = v),
                tabs: const [
                  GlassTabItem(label: 'Frost', icon: Icons.blur_on_rounded),
                  GlassTabItem(label: 'Motion', icon: Icons.waves_rounded),
                  GlassTabItem(label: 'Code', icon: Icons.code_rounded),
                ],
              ),
            ),
            _StateSpecimen(
              label: 'DISABLED',
              child: GlassSegmentedTabs(
                enabled: false,
                selectedIndex: 0,
                onChanged: null,
                tabs: const [
                  GlassTabItem(label: 'Locked'),
                  GlassTabItem(label: 'State'),
                ],
              ),
            ),
          ],
        ),
      );
    },
    buildInspector: (context, controller) => [
      _SizeSelector(controller: controller),
      _InspectorChoice<int>(
        label: 'Tab Count',
        value: controller.inspector.tabCount,
        options: const [(2, '2'), (3, '3'), (4, '4')],
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.tabCount = v),
      ),
      _InspectorToggle(
        label: 'Show Icons',
        value: controller.inspector.tabIcons,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.tabIcons = v),
      ),
      _InspectorToggle(
        label: 'Expanded Width',
        value: controller.inspector.expanded,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.expanded = v),
      ),
      _InspectorToggle(
        label: 'Disable Last Tab',
        value: controller.inspector.tabDisabledItem,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.tabDisabledItem = v,
        ),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassSegmentedTabs(
  size: GlassControlSize.${s.controlSize.name},
  expanded: ${s.expanded},
  enabled: ${!s.disabled},
  selectedIndex: 0,
  onChanged: (index) {},
  tabs: const [
    GlassTabItem(label: 'Preview'${s.tabIcons ? ', icon: Icons.visibility_outlined' : ''}),
    GlassTabItem(label: 'Motion'${s.tabIcons ? ', icon: Icons.waves_rounded' : ''}),
    ${s.tabCount >= 3 ? "GlassTabItem(label: 'Tokens'${s.tabIcons ? ', icon: Icons.palette_outlined' : ''}${s.tabDisabledItem && s.tabCount == 3 ? ', enabled: false' : ''})," : ''}
    ${s.tabCount >= 4 ? "GlassTabItem(label: 'Specs'${s.tabIcons ? ', icon: Icons.tune_rounded' : ''}${s.tabDisabledItem ? ', enabled: false' : ''})," : ''}
  ],
)''',
  ),

  // 8. GlassSwitch
  ComponentSpec(
    id: 'switch',
    name: 'GlassSwitch',
    category: ComponentCategory.selection,
    verb: 'Flip',
    summary:
        'Glass toggle switch whose glass thumb stretches horizontally mid-travel.',
    buildLivePreview: (context, controller) =>
        _SwitchDemo(controller: controller),
    buildStatesMatrix: (context, controller) {
      bool offSample = false;
      bool onSample = true;
      return StatefulBuilder(
        builder: (context, setState) => _StateGrid(
          children: [
            _StateSpecimen(
              label: 'OFF',
              child: GlassSwitch(
                value: offSample,
                onChanged: (v) => setState(() => offSample = v),
                label: offSample ? 'On' : 'Off',
              ),
            ),
            _StateSpecimen(
              label: 'ON',
              child: GlassSwitch(
                value: onSample,
                onChanged: (v) => setState(() => onSample = v),
                label: onSample ? 'On' : 'Off',
              ),
            ),
            const _StateSpecimen(
              label: 'DISABLED OFF',
              child: GlassSwitch(
                value: false,
                enabled: false,
                onChanged: null,
              ),
            ),
            const _StateSpecimen(
              label: 'DISABLED ON',
              child: GlassSwitch(
                value: true,
                enabled: false,
                onChanged: null,
              ),
            ),
          ],
        ),
      );
    },
    buildInspector: (context, controller) => [
      _InspectorToggle(
        label: 'Show Label',
        value: controller.inspector.switchWithLabel,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.switchWithLabel = v,
        ),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassSwitch(
  value: true,
  enabled: ${!s.disabled},
  ${s.switchWithLabel ? "label: 'Notifications'," : '// label: null,'}
  onChanged: ${s.disabled ? 'null' : '(value) {}'},
)''',
  ),

  // 9. GlassCheckbox
  ComponentSpec(
    id: 'checkbox',
    name: 'GlassCheckbox',
    category: ComponentCategory.selection,
    verb: 'Tick',
    summary:
        'Glass cap with custom-drawn animated checkmark, tristate dash, and spring pop.',
    buildLivePreview: (context, controller) =>
        _CheckboxDemo(controller: controller),
    buildStatesMatrix: (context, controller) {
      bool? uncheckedSample = false;
      bool? checkedSample = true;
      bool? mixedSample;
      return StatefulBuilder(
        builder: (context, setState) => _StateGrid(
          children: [
            _StateSpecimen(
              label: 'UNCHECKED',
              child: GlassCheckbox(
                value: uncheckedSample,
                onChanged: (v) => setState(() => uncheckedSample = v),
                label: 'Unchecked',
              ),
            ),
            _StateSpecimen(
              label: 'CHECKED',
              child: GlassCheckbox(
                value: checkedSample,
                onChanged: (v) => setState(() => checkedSample = v),
                label: 'Checked',
              ),
            ),
            _StateSpecimen(
              label: 'INDETERMINATE',
              child: GlassCheckbox(
                tristate: true,
                value: mixedSample,
                onChanged: (v) => setState(() => mixedSample = v),
                label: 'Mixed',
              ),
            ),
            const _StateSpecimen(
              label: 'DISABLED',
              child: GlassCheckbox(
                value: true,
                enabled: false,
                onChanged: null,
                label: 'Disabled',
              ),
            ),
          ],
        ),
      );
    },
    buildInspector: (context, controller) => [
      _InspectorToggle(
        label: 'Tristate',
        value: controller.inspector.checkboxTristate,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.checkboxTristate = v,
        ),
      ),
      _InspectorToggle(
        label: 'Show Label',
        value: controller.inspector.checkboxWithLabel,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.checkboxWithLabel = v,
        ),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassCheckbox(
  value: ${s.checkboxTristate ? 'null' : 'true'},
  tristate: ${s.checkboxTristate},
  enabled: ${!s.disabled},
  ${s.checkboxWithLabel ? "label: 'Enable specular rim'," : '// label: null,'}
  onChanged: ${s.disabled ? 'null' : '(value) {}'},
)''',
  ),

  // 10. GlassSelect
  ComponentSpec(
    id: 'select',
    name: 'GlassSelect',
    category: ComponentCategory.selection,
    verb: 'Stretch',
    summary:
        'Anchored glass dropdown menu with viewport-aware flip and arrow navigation.',
    buildLivePreview: (context, controller) =>
        _SelectDemo(controller: controller),
    buildStatesMatrix: (context, controller) {
      String? placeholderVal;
      String? selectedVal = 'coastal';
      String? errorVal;
      return StatefulBuilder(
        builder: (context, setState) => _StateGrid(
          children: [
            _StateSpecimen(
              label: 'PLACEHOLDER',
              child: SizedBox(
                width: 220,
                child: GlassSelect<String>(
                  value: placeholderVal,
                  placeholder: 'Choose backdrop',
                  onChanged: (v) => setState(() => placeholderVal = v),
                  items: const [
                    GlassSelectItem(value: 'coastal', label: 'Coastal Mesh'),
                    GlassSelectItem(value: 'aurora', label: 'Drift Aurora'),
                  ],
                ),
              ),
            ),
            _StateSpecimen(
              label: 'SELECTED',
              child: SizedBox(
                width: 220,
                child: GlassSelect<String>(
                  value: selectedVal,
                  onChanged: (v) => setState(() => selectedVal = v),
                  items: const [
                    GlassSelectItem(
                      value: 'coastal',
                      label: 'Coastal Mesh',
                      leading: Icon(Icons.waves_rounded),
                    ),
                    GlassSelectItem(
                      value: 'aurora',
                      label: 'Drift Aurora',
                      leading: Icon(Icons.auto_awesome_rounded),
                    ),
                  ],
                ),
              ),
            ),
            _StateSpecimen(
              label: 'ERROR',
              child: SizedBox(
                width: 220,
                child: GlassSelect<String>(
                  value: errorVal,
                  errorText: errorVal == null ? 'Selection required' : null,
                  onChanged: (v) => setState(() => errorVal = v),
                  items: const [
                    GlassSelectItem(value: 'a', label: 'Option A'),
                    GlassSelectItem(value: 'b', label: 'Option B'),
                  ],
                ),
              ),
            ),
            const _StateSpecimen(
              label: 'DISABLED',
              child: SizedBox(
                width: 220,
                child: GlassSelect<String>(
                  value: 'coastal',
                  enabled: false,
                  onChanged: null,
                  items: [
                    GlassSelectItem(value: 'coastal', label: 'Disabled'),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
    buildInspector: (context, controller) => [
      _InspectorToggle(
        label: 'Leading Icons',
        value: controller.inspector.selectLeadingIcons,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.selectLeadingIcons = v,
        ),
      ),
      _InspectorToggle(
        label: 'Error State',
        value: controller.inspector.selectHasError,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.selectHasError = v,
        ),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassSelect<String>(
  label: 'Target Runtime',
  value: 'impeller',
  enabled: ${!s.disabled},
  ${s.selectHasError ? "errorText: 'Please choose a supported renderer'," : '// errorText: null,'}
  onChanged: ${s.disabled ? 'null' : '(value) {}'},
  items: const [
    GlassSelectItem(value: 'impeller', label: 'Impeller Metal/Vulkan'${s.selectLeadingIcons ? ', leading: Icon(Icons.bolt_rounded)' : ''}),
    GlassSelectItem(value: 'canvaskit', label: 'Web CanvasKit'${s.selectLeadingIcons ? ', leading: Icon(Icons.public_rounded)' : ''}),
    GlassSelectItem(value: 'skia', label: 'Skia Desktop'${s.selectLeadingIcons ? ', leading: Icon(Icons.desktop_mac_rounded)' : ''}),
  ],
)''',
  ),

  // 11. GlassTextField
  ComponentSpec(
    id: 'text-field',
    name: 'GlassTextField',
    category: ComponentCategory.inputs,
    verb: 'Type',
    summary:
        'Glass input well with animated focus rim, morphing clear pill, and damped error shake.',
    buildLivePreview: (context, controller) =>
        _TextFieldDemo(controller: controller),
    buildStatesMatrix: (context, controller) => const _StateGrid(
      children: [
        _StateSpecimen(
          label: 'EMPTY',
          child: SizedBox(
            width: 220,
            child: GlassTextField(
              hintText: 'Project slug',
            ),
          ),
        ),
        _StateSpecimen(
          label: 'FILLED + CLEAR',
          child: SizedBox(
            width: 220,
            child: _StatefulSampleTextField(),
          ),
        ),
        _StateSpecimen(
          label: 'ERROR',
          child: SizedBox(
            width: 220,
            child: GlassTextField(
              hintText: 'API key',
              errorText: 'Minimum 8 characters',
            ),
          ),
        ),
        _StateSpecimen(
          label: 'DISABLED',
          child: SizedBox(
            width: 220,
            child: GlassTextField(
              hintText: 'Read-only field',
              enabled: false,
            ),
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      _InspectorToggle(
        label: 'Prefix Icon',
        value: controller.inspector.textPrefixIcon,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.textPrefixIcon = v,
        ),
      ),
      _InspectorToggle(
        label: 'Clear Button',
        value: controller.inspector.textClearButton,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.textClearButton = v,
        ),
      ),
      _InspectorToggle(
        label: 'Obscure Text',
        value: controller.inspector.textObscure,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.textObscure = v,
        ),
      ),
      _InspectorToggle(
        label: 'Error State',
        value: controller.inspector.textHasError,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.textHasError = v,
        ),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassTextField(
  label: 'Workspace Alias',
  hintText: 'frosted-glass-ui',
  ${s.textPrefixIcon ? 'prefixIcon: const Icon(Icons.alternate_email_rounded),' : '// prefixIcon: null,'}
  showClearButton: ${s.textClearButton},
  obscureText: ${s.textObscure},
  enabled: ${!s.disabled},
  ${s.textHasError ? "errorText: 'Alias contains invalid characters'," : '// errorText: null,'}
  onChanged: (value) {},
)''',
  ),

  // 12. GlassSlider
  ComponentSpec(
    id: 'slider',
    name: 'GlassSlider',
    category: ComponentCategory.inputs,
    verb: 'Slide',
    summary:
        'Glass slider track with lens-expanding thumb, tabular value bubble, and discrete ticks.',
    buildLivePreview: (context, controller) =>
        _SliderDemo(controller: controller),
    buildStatesMatrix: (context, controller) {
      double contVal = 0.68;
      double discVal = 60;
      return StatefulBuilder(
        builder: (context, setState) => _StateGrid(
          children: [
            _StateSpecimen(
              label: 'CONTINUOUS',
              child: SizedBox(
                width: 220,
                child: GlassSlider(
                  value: contVal,
                  onChanged: (v) => setState(() => contVal = v),
                ),
              ),
            ),
            _StateSpecimen(
              label: 'DISCRETE (5)',
              child: SizedBox(
                width: 220,
                child: GlassSlider(
                  value: discVal,
                  min: 0,
                  max: 100,
                  divisions: 5,
                  onChanged: (v) => setState(() => discVal = v),
                ),
              ),
            ),
            const _StateSpecimen(
              label: 'DISABLED',
              child: SizedBox(
                width: 220,
                child: GlassSlider(
                  value: 0.4,
                  enabled: false,
                  onChanged: null,
                ),
              ),
            ),
          ],
        ),
      );
    },
    buildInspector: (context, controller) => [
      _InspectorToggle(
        label: 'Discrete Steps (5)',
        value: controller.inspector.sliderDiscrete,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.sliderDiscrete = v,
        ),
      ),
      _InspectorToggle(
        label: 'Value Bubble',
        value: controller.inspector.sliderValueBubble,
        onChanged: (v) => controller.updateInspector(
          () => controller.inspector.sliderValueBubble = v,
        ),
      ),
      _InspectorToggle(
        label: 'Disabled',
        value: controller.inspector.disabled,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.disabled = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassSlider(
  value: ${s.sliderDiscrete ? '60' : '0.68'},
  min: 0,
  max: ${s.sliderDiscrete ? '100' : '1.0'},
  ${s.sliderDiscrete ? 'divisions: 5,' : '// divisions: null,'}
  showValueBubble: ${s.sliderValueBubble},
  enabled: ${!s.disabled},
  onChanged: ${s.disabled ? 'null' : '(value) {}'},
)''',
  ),

  // 13. GlassBadge
  ComponentSpec(
    id: 'badge',
    name: 'GlassBadge',
    category: ComponentCategory.overlays,
    verb: 'Flow',
    summary:
        'Compact glass pill badge with semantic accent tones and optional pulsing status dot.',
    buildLivePreview: (context, controller) {
      final s = controller.inspector;
      final theme = GlassTheme.of(context);
      final isDark = theme.isDark;
      final borderColor =
          isDark ? const Color(0x1FFFFFFF) : const Color(0x1A000000);
      return Stack(
        alignment: Alignment.center,
        children: [
          _StageRadialGrid(isDark: isDark),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 300,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: LiquidBackdrop.present(context) ? Colors.transparent : isDark
                      ? const Color(0xE00D0E10)
                      : const Color(0xEBFFFFFF),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Release Notes',
                      style: TextStyle(
                        color: theme.primaryInk,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Optical glass sliders, switches, tabs, and badges across six platforms.',
                      style: TextStyle(
                        color: theme.secondaryInk,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: -10,
                right: -10,
                child: GlassTheme(
                  data: s.badgeTone == GlassTone.accent
                      ? theme.copyWith(accent: const Color(0xFFEA580C))
                      : theme,
                  child: GlassBadge(
                    label: 'New',
                    tone: s.badgeTone,
                    size: s.controlSize,
                    showDot: s.badgeDot,
                    pulseDot: s.badgePulse,
                    leadingIcon: s.badgeIcon ? Icons.verified_rounded : null,
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
    buildStatesMatrix: (context, controller) => const _StateGrid(
      children: [
        _StateSpecimen(
          label: 'NEUTRAL',
          child: GlassBadge(
            label: 'Neutral',
            tone: GlassTone.neutral,
          ),
        ),
        _StateSpecimen(
          label: 'ACCENT + PULSE',
          child: GlassBadge(
            label: 'Live',
            tone: GlassTone.accent,
            showDot: true,
            pulseDot: true,
          ),
        ),
        _StateSpecimen(
          label: 'SUCCESS',
          child: GlassBadge(
            label: 'Healthy',
            tone: GlassTone.success,
            showDot: true,
          ),
        ),
        _StateSpecimen(
          label: 'WARNING',
          child: GlassBadge(
            label: 'Pending',
            tone: GlassTone.warning,
            leadingIcon: Icons.schedule_rounded,
          ),
        ),
        _StateSpecimen(
          label: 'DANGER',
          child: GlassBadge(
            label: 'Blocked',
            tone: GlassTone.danger,
            showDot: true,
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      _InspectorChoice<GlassTone>(
        label: 'Tone',
        value: controller.inspector.badgeTone,
        options: const [
          (GlassTone.neutral, 'Neutral'),
          (GlassTone.accent, 'Accent'),
          (GlassTone.success, 'Success'),
          (GlassTone.warning, 'Warning'),
          (GlassTone.danger, 'Danger'),
          (GlassTone.info, 'Info'),
        ],
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.badgeTone = v),
      ),
      _SizeSelector(controller: controller),
      _InspectorToggle(
        label: 'Status Dot',
        value: controller.inspector.badgeDot,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.badgeDot = v),
      ),
      _InspectorToggle(
        label: 'Pulse Dot',
        value: controller.inspector.badgePulse,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.badgePulse = v),
      ),
      _InspectorToggle(
        label: 'Leading Icon',
        value: controller.inspector.badgeIcon,
        onChanged: (v) =>
            controller.updateInspector(() => controller.inspector.badgeIcon = v),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

GlassBadge(
  label: 'Frosted Glass 0.1',
  tone: GlassTone.${s.badgeTone.name},
  size: GlassControlSize.${s.controlSize.name},
  showDot: ${s.badgeDot},
  pulseDot: ${s.badgePulse},
  ${s.badgeIcon ? 'leadingIcon: Icons.verified_rounded,' : '// leadingIcon: null,'}
)''',
  ),

  // 14. GlassDialog
  ComponentSpec(
    id: 'dialog',
    name: 'GlassDialog',
    category: ComponentCategory.overlays,
    verb: 'Rise',
    summary:
        'A glass dialog rises over a dimmed page.',
    buildLivePreview: (context, controller) {
      final isDark = GlassTheme.of(context).isDark;
      return Stack(
        alignment: Alignment.center,
        children: [
          _StageRadialGrid(isDark: isDark),
          if (!LiquidBackdrop.present(context))
            IgnorePointer(
              child: Wrap(
                spacing: 14,
                runSpacing: 14,
                alignment: WrapAlignment.center,
                children: [
                  for (final c in const [
                    Color(0xFF0A84FF),
                    Color(0xFFFF6B3D),
                    Color(0xFF30D158),
                  ])
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: c.withValues(alpha: isDark ? 0.34 : 0.28),
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                ],
              ),
            ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GlassDialog(
                  maxWidth: 380,
                  title: const Text('Promote Build'),
                  content: const Text(
                    'This inline GlassDialog specimen sits directly over the active backdrop. Launch the modal version to inspect the dimmed barrier scrim.',
                  ),
                  actions: [
                    GlassButton(
                      size: GlassControlSize.sm,
                      variant: GlassButtonVariant.subtle,
                      onPressed: () => controller.toastController.show(
                        title: 'Inline cancel tapped',
                        tone: GlassTone.neutral,
                      ),
                      child: const Text('Dismiss'),
                    ),
                    GlassButton(
                      size: GlassControlSize.sm,
                      variant: GlassButtonVariant.tinted,
                      onPressed: () {
                        unawaited(
                          showGlassDialog<void>(
                            useRootNavigator: false,
                            context: context,
                            title: const Text('Modal Dialog'),
                            content: const Text(
                              'Press Escape or tap outside the glass pane to dismiss.',
                            ),
                            actions: [
                              GlassButton(
                                size: GlassControlSize.sm,
                                variant: GlassButtonVariant.subtle,
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Cancel'),
                              ),
                              GlassButton(
                                size: GlassControlSize.sm,
                                variant: GlassButtonVariant.tinted,
                                onPressed: () {
                                  Navigator.of(context).pop();
                                  controller.toastController.show(
                                    title: 'Modal confirmed',
                                    tone: GlassTone.success,
                                  );
                                },
                                child: const Text('Confirm'),
                              ),
                            ],
                          ),
                        );
                      },
                      child: const Text('Launch Modal Dialog'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    },
    buildStatesMatrix: (context, controller) => _StateGrid(
      children: [
        _StateSpecimen(
          label: 'STANDARD',
          child: GlassDialog(
            maxWidth: 250,
            title: const Text('Sync Complete'),
            content: const Text('All 16 components verified.'),
            actions: [
              GlassButton(
                size: GlassControlSize.sm,
                variant: GlassButtonVariant.tinted,
                onPressed: () {},
                child: const Text('OK'),
              ),
            ],
          ),
        ),
        _StateSpecimen(
          label: 'DESTRUCTIVE',
          child: GlassDialog(
            maxWidth: 250,
            title: const Text('Revoke Token'),
            content: const Text('Clients must re-authenticate.'),
            actions: [
              GlassButton(
                size: GlassControlSize.sm,
                variant: GlassButtonVariant.subtle,
                onPressed: () {},
                child: const Text('Keep'),
              ),
              GlassTheme(
                data: GlassTheme.of(context).copyWith(
                  tinted: GlassTheme.of(context).tinted.copyWith(
                    fillColor: GlassTheme.of(context).isDark
                        ? const Color(0xFFFF4245)
                        : const Color(0xFFFF383C),
                  ),
                  accentHover: GlassTheme.of(context).isDark
                      ? const Color(0xFFFF5C5F)
                      : const Color(0xFFE63034),
                ),
                child: GlassButton(
                  size: GlassControlSize.sm,
                  variant: GlassButtonVariant.tinted,
                  onPressed: () {},
                  child: const Text('Revoke'),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: GlassButton(
          expanded: true,
          variant: GlassButtonVariant.tinted,
          onPressed: () => showGlassDialog<void>(
            useRootNavigator: false,
            context: context,
            title: const Text('Modal Dialog'),
            content: const Text(
              'Prominent glass modal with gentle rise spring and Escape dismissal.',
            ),
            actions: [
              GlassButton(
                size: GlassControlSize.sm,
                variant: GlassButtonVariant.tinted,
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
          child: const Text('Launch Modal Dialog'),
        ),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

await showGlassDialog<void>(
  context: context,
  title: const Text('Promote Build'),
  content: const Text('Publish glass components to production.'),
  actions: [
    GlassButton(
      size: GlassControlSize.sm,
      variant: GlassButtonVariant.subtle,
      onPressed: () => Navigator.of(context).pop(),
      child: const Text('Cancel'),
    ),
    GlassButton(
      size: GlassControlSize.sm,
      variant: GlassButtonVariant.tinted,
      onPressed: () => Navigator.of(context).pop(),
      child: const Text('Confirm'),
    ),
  ],
);''',
  ),

  // 15. GlassSheet
  ComponentSpec(
    id: 'sheet',
    name: 'GlassSheet',
    category: ComponentCategory.overlays,
    verb: 'Unfold',
    summary:
        'Glass bottom or side sheet with drag handle, rubber-band rebound, and flick dismiss.',
    buildLivePreview: (context, controller) {
      final isDark = GlassTheme.of(context).isDark;
      var inlineDismissed = false;
      return Stack(
        alignment: Alignment.center,
        children: [
          _StageRadialGrid(isDark: isDark),
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    GlassButton(
                      variant: GlassButtonVariant.tinted,
                      leading: const Icon(Icons.vertical_align_bottom_rounded),
                      onPressed: () => showGlassSheet<void>(
                        useRootNavigator: false,
                        context: context,
                        side: GlassSheetSide.bottom,
                        title: const Text('Bottom Sheet'),
                        builder: (sheetCtx) => Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Drag the top handle downward past 35% to dismiss, or pull upward for rubber-band rebound.',
                            ),
                            const SizedBox(height: 16),
                            GlassButton(
                              variant: GlassButtonVariant.tinted,
                              onPressed: () => Navigator.of(sheetCtx).pop(),
                              child: const Text('Done'),
                            ),
                          ],
                        ),
                      ),
                      child: const Text('Open Bottom Sheet'),
                    ),
                    GlassButton(
                      variant: GlassButtonVariant.regular,
                      leading: const Icon(Icons.dock_rounded),
                      onPressed: () => showGlassSheet<void>(
                        useRootNavigator: false,
                        context: context,
                        side: GlassSheetSide.trailing,
                        title: const Text('Side Inspector Sheet'),
                        builder: (sheetCtx) => Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Side sheet anchored to the trailing edge on wide viewports.',
                            ),
                            const SizedBox(height: 16),
                            GlassButton(
                              variant: GlassButtonVariant.tinted,
                              onPressed: () => Navigator.of(sheetCtx).pop(),
                              child: const Text('Close Sheet'),
                            ),
                          ],
                        ),
                      ),
                      child: const Text('Open Side Sheet'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                StatefulBuilder(
                  builder: (ctx, setInlineState) {
                    if (inlineDismissed) {
                      return GlassButton(
                        variant: GlassButtonVariant.subtle,
                        leading: const Icon(Icons.refresh_rounded, size: 16),
                        onPressed: () =>
                            setInlineState(() => inlineDismissed = false),
                        child: const Text('Restore Inline Sheet'),
                      );
                    }
                    return SizedBox(
                      width: 340,
                      child: GlassSheet(
                        title: const Text('Inline Bottom Sheet'),
                        onDismissRequested: () {
                          setInlineState(() => inlineDismissed = true);
                          controller.toastController.show(
                            title: 'Inline sheet dismissed',
                            tone: GlassTone.info,
                          );
                        },
                        child: const Text(
                          'Grab the pill handle above to test 1:1 downward drag and 0.25x upward rubber-band resistance.',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      );
    },
    buildStatesMatrix: (context, controller) => const _StateGrid(
      children: [
        _StateSpecimen(
          label: 'BOTTOM SHEET',
          child: SizedBox(
            width: 240,
            child: GlassSheet(
              title: Text('Bottom'),
              child: Text('Drag handle & rubber band.'),
            ),
          ),
        ),
        _StateSpecimen(
          label: 'SIDE SHEET',
          child: SizedBox(
            width: 240,
            height: 140,
            child: GlassSheet(
              side: GlassSheetSide.trailing,
              title: Text('Trailing'),
              child: Text('Anchored right pane.'),
            ),
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GlassButton(
          expanded: true,
          variant: GlassButtonVariant.tinted,
          onPressed: () => showGlassSheet<void>(
            useRootNavigator: false,
            context: context,
            side: GlassSheetSide.bottom,
            title: const Text('Bottom Sheet'),
            builder: (ctx) => GlassButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Dismiss'),
            ),
          ),
          child: const Text('Open Bottom Sheet'),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GlassButton(
          expanded: true,
          onPressed: () => showGlassSheet<void>(
            useRootNavigator: false,
            context: context,
            side: GlassSheetSide.trailing,
            title: const Text('Side Sheet'),
            builder: (ctx) => GlassButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Dismiss'),
            ),
          ),
          child: const Text('Open Side Sheet'),
        ),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

await showGlassSheet<void>(
  context: context,
  side: GlassSheetSide.bottom,
  title: const Text('Display Settings'),
  builder: (sheetContext) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('Drag handle downward to dismiss.'),
      const SizedBox(height: 16),
      GlassButton(
        onPressed: () => Navigator.of(sheetContext).pop(),
        child: const Text('Done'),
      ),
    ],
  ),
);''',
  ),

  // 16. GlassToast
  ComponentSpec(
    id: 'toast',
    name: 'GlassToast',
    category: ComponentCategory.overlays,
    verb: 'Arrive',
    summary:
        'Stacked prominent glass toast notifications with auto-dismiss progress hairline and swipe-to-dismiss.',
    buildLivePreview: (context, controller) {
      final isDark = GlassTheme.of(context).isDark;
      return Stack(
        alignment: Alignment.center,
        children: [
          _StageRadialGrid(isDark: isDark),
          SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    GlassButton(
                      variant: GlassButtonVariant.tinted,
                      leading: const Icon(Icons.notifications_active_outlined),
                      onPressed: () => controller.toastController.show(
                        title: 'Snippet synced',
                        message: 'Swipe horizontally or wait for auto-dismiss.',
                        tone: GlassTone.success,
                        actionLabel: 'Undo',
                        onAction: () => controller.toastController.clear(),
                      ),
                      child: const Text('Show Toast'),
                    ),
                    GlassButton(
                      variant: GlassButtonVariant.regular,
                      leading: const Icon(Icons.layers_rounded),
                      onPressed: () {
                        controller.toastController.show(
                          title: '1. Backdrop calibrated',
                          tone: GlassTone.info,
                        );
                        controller.toastController.show(
                          title: '2. High contrast checked',
                          tone: GlassTone.warning,
                        );
                        controller.toastController.show(
                          title: '3. Stack ready',
                          message: 'Up to 3 toasts stack cleanly.',
                          tone: GlassTone.success,
                        );
                      },
                      child: const Text('Stack 3 Toasts'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const GlassToast(
                  title: 'Inline Toast Specimen',
                  message: 'Prominent glass with live status tone.',
                  tone: GlassTone.accent,
                ),
              ],
            ),
          ),
        ],
      );
    },
    buildStatesMatrix: (context, controller) => const _StateGrid(
      children: [
        _StateSpecimen(
          label: 'INFO',
          child: GlassToast(
            maxWidth: 260,
            title: 'Info notice',
            message: 'Changes saved.',
            tone: GlassTone.info,
          ),
        ),
        _StateSpecimen(
          label: 'SUCCESS',
          child: GlassToast(
            maxWidth: 260,
            title: 'Build verified',
            message: 'Zero analyzer issues.',
            tone: GlassTone.success,
          ),
        ),
        _StateSpecimen(
          label: 'WARNING',
          child: GlassToast(
            maxWidth: 260,
            title: 'High sigma warning',
            message: 'Keep sigma <= 28.',
            tone: GlassTone.warning,
          ),
        ),
        _StateSpecimen(
          label: 'DANGER',
          child: GlassToast(
            maxWidth: 260,
            title: 'Network timeout',
            message: 'Retry slide confirmation.',
            tone: GlassTone.danger,
          ),
        ),
      ],
    ),
    buildInspector: (context, controller) => [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GlassButton(
          expanded: true,
          variant: GlassButtonVariant.tinted,
          onPressed: () => controller.toastController.show(
            title: 'Glass notification',
            message: 'Auto-dismisses in 4 seconds.',
            tone: GlassTone.success,
          ),
          child: const Text('Trigger Toast'),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: GlassButton(
          expanded: true,
          onPressed: () => controller.toastController.clear(),
          child: const Text('Clear Active Toasts'),
        ),
      ),
    ],
    buildSnippet: (s) => '''import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:frosted_glass/frosted_glass.dart';

final toastController = GlassToastController();

toastController.show(
  title: 'Deployment complete',
  message: 'All six platform runners generated.',
  tone: GlassTone.success,
  actionLabel: 'View',
  onAction: () {},
);''',
  ),
];

/// Looks up a component specification by route ID.
ComponentSpec? findComponentById(String? id) {
  if (id == null) {
    return null;
  }
  for (final spec in kComponentCatalog) {
    if (spec.id == id) {
      return spec;
    }
  }
  return null;
}

class _DraggableSurfaceStage extends StatefulWidget {
  const _DraggableSurfaceStage({
    required this.controller,
    required this.isCard,
  });

  final GalleryController controller;
  final bool isCard;

  @override
  State<_DraggableSurfaceStage> createState() => _DraggableSurfaceStageState();
}

class _DraggableSurfaceStageState extends State<_DraggableSurfaceStage>
    with SingleTickerProviderStateMixin {
  Offset _offset = Offset.zero;
  late final AnimationController _marqueeController;

  @override
  void initState() {
    super.initState();
    _marqueeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (GlassTheme.of(context).reducedMotion ||
        LiquidBackdrop.present(context)) {
      _marqueeController.stop();
    } else if (!_marqueeController.isAnimating) {
      _marqueeController.repeat();
    }
  }

  @override
  void dispose() {
    _marqueeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final theme = GlassTheme.of(context);
    final canDrag = s.dragSurface;
    final liquid = _usesLiquid(context, widget.controller);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wideCards = widget.isCard && constraints.maxWidth >= 560;
        final maxX = ((constraints.maxWidth - (wideCards ? 480 : 260)) / 2)
            .clamp(0.0, 200.0);
        final maxY = ((constraints.maxHeight - 190) / 2).clamp(0.0, 120.0);
        final clamped = Offset(
          _offset.dx.clamp(-maxX, maxX),
          _offset.dy.clamp(-maxY, maxY),
        );

        Widget buildWeatherCard() {
          return SizedBox(
            width: 214,
            child: GlassCard(
              tier: s.tier,
              blurSigma: s.blurSigma,
              borderRadius: BorderRadius.circular(s.borderRadius),
              selected: s.selected,
              enabled: !s.disabled,
              showSpecularRim: s.showSpecularRim,
              onTap: s.interactive
                  ? () => widget.controller.toastController.show(
                      title: 'Weather card tapped',
                      tone: GlassTone.accent,
                    )
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Cupertino',
                        style: TextStyle(
                          color: theme.secondaryInk,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.near_me_rounded,
                        size: 12,
                        color: theme.secondaryInk,
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '16°',
                    style: TextStyle(
                      color: theme.primaryInk,
                      fontSize: 40,
                      fontWeight: FontWeight.w300,
                      letterSpacing: -1.4,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Icon(Icons.cloud_rounded, size: 18, color: theme.primaryInk),
                  const SizedBox(height: 4),
                  Text(
                    'Cloudy',
                    style: TextStyle(
                      color: theme.primaryInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'H:19°  L:15°',
                    style: TextStyle(color: theme.secondaryInk, fontSize: 12),
                  ),
                ],
              ),
            ),
          );
        }

        Widget buildAgendaCard() {
          return SizedBox(
            width: 260,
            child: GlassCard(
              tier: s.tier,
              blurSigma: s.blurSigma,
              borderRadius: BorderRadius.circular(s.borderRadius),
              selected: s.selected,
              enabled: !s.disabled,
              showSpecularRim: s.showSpecularRim,
              onTap: s.interactive
                  ? () => widget.controller.toastController.show(
                      title: 'GlassCard activated',
                      tone: GlassTone.accent,
                    )
                  : null,
              header: Row(
                children: [
                  const Text('Friday'),
                  const Spacer(),
                  GlassBadge(label: s.tier.name, tone: GlassTone.accent),
                ],
              ),
              footer: Text(
                canDrag
                    ? 'Drag across the light bands'
                    : 'Sharp foreground ink at 1.0 scale',
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _AgendaRow(
                    barColor: Color(0xFF0A84FF),
                    title: 'Design review',
                    subtitle: '10:00 · Studio',
                  ),
                  SizedBox(height: 8),
                  _AgendaRow(
                    barColor: Color(0xFFFF6B3D),
                    title: 'Team standup',
                    subtitle: '14:30 · Room 4',
                  ),
                ],
              ),
            ),
          );
        }

        final Widget specimen = widget.isCard
            ? (wideCards
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        buildWeatherCard(),
                        const SizedBox(width: 14),
                        buildAgendaCard(),
                      ],
                    )
                  : buildAgendaCard())
            : SizedBox(
                width: 256,
                child: GlassSurface(
                  tier: s.tier,
                  blurSigma: s.blurSigma,
                  borderRadius: BorderRadius.circular(s.borderRadius),
                  showSpecularRim: s.showSpecularRim,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        liquid ? 'Liquid Glass' : 'Frosted Glass',
                        style: TextStyle(
                          color: !liquid && s.tier == GlassMaterialTier.tinted
                              ? theme.onAccent
                              : theme.primaryInk,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        canDrag
                            ? 'Drag me across the grid.'
                            : 'Toggle Drag Surface in Inspector to test live refraction.',
                        style: TextStyle(
                          color: !liquid && s.tier == GlassMaterialTier.tinted
                              ? theme.onAccent.withValues(alpha: 0.9)
                              : theme.secondaryInk,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              );

        return SizedBox(
          height: 292,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (!LiquidBackdrop.present(context))
                // Drifting vibrant pill rows behind GlassSurface / GlassCard so
                // live BackdropFilter refraction is unmistakably legible.
                IgnorePointer(
                  child: ClipRect(
                    child: AnimatedBuilder(
                      animation: _marqueeController,
                      builder: (context, _) {
                        final phase = _marqueeController.value;
                        const colors = [
                          Color(0xFF0A84FF),
                          Color(0xFFFF6B3D),
                          Color(0xFF30D158),
                          Color(0xFFFF375F),
                          Color(0xFFFFD60A),
                          Color(0xFFBF5AF2),
                        ];
                        final shift1 = (phase - 0.5) * 140.0;
                        final shift2 = (0.5 - phase) * 140.0;
                        Widget buildPillRow(double dx, int offset) {
                          return Transform.translate(
                            offset: Offset(dx, 0),
                            child: OverflowBox(
                              fit: OverflowBoxFit.deferToChild,
                              maxWidth: double.infinity,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var i = 0; i < 6; i++) ...[
                                    if (i > 0) const SizedBox(width: 12),
                                    Container(
                                      width: 84,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color:
                                            colors[(i + offset) % colors.length],
                                        borderRadius: GlassRadii.pillRadius,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            buildPillRow(shift1, 0),
                            const SizedBox(height: 12),
                            buildPillRow(shift2, 3),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              Transform.translate(
                offset: clamped,
                child: GestureDetector(
                  onPanUpdate: canDrag
                      ? (d) {
                          setState(() {
                            _offset = Offset(
                              (clamped.dx + d.delta.dx).clamp(-maxX, maxX),
                              (clamped.dy + d.delta.dy).clamp(-maxY, maxY),
                            );
                          });
                        }
                      : null,
                  child: MouseRegion(
                    cursor: canDrag
                        ? SystemMouseCursors.grab
                        : SystemMouseCursors.basic,
                    child: specimen,
                  ),
                ),
              ),
              if (canDrag && clamped != Offset.zero)
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: GlassButton(
                    size: GlassControlSize.sm,
                    variant: GlassButtonVariant.subtle,
                    onPressed: () => setState(() => _offset = Offset.zero),
                    child: const Text('Center'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow({
    required this.barColor,
    required this.title,
    required this.subtitle,
  });

  final Color barColor;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    return Row(
      children: [
        Container(
          width: 3,
          height: 28,
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: GlassRadii.pillRadius,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.secondaryInk,
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionButtonDemo extends StatefulWidget {
  const _ActionButtonDemo({required this.controller});
  final GalleryController controller;

  @override
  State<_ActionButtonDemo> createState() => _ActionButtonDemoState();
}

class _ActionButtonDemoState extends State<_ActionButtonDemo> {
  GlassActionState _liveState = GlassActionState.idle;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _triggerCycle() {
    if (_liveState == GlassActionState.busy) {
      return;
    }
    _timer?.cancel();
    setState(() => _liveState = GlassActionState.busy);
    _timer = Timer(const Duration(milliseconds: 1100), () {
      if (!mounted) {
        return;
      }
      final ok = widget.controller.inspector.actionOutcomeSuccess;
      setState(() {
        _liveState = ok ? GlassActionState.success : GlassActionState.error;
      });
      _timer = Timer(const Duration(milliseconds: 1600), () {
        if (mounted) {
          setState(() => _liveState = GlassActionState.idle);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final effectiveState = s.forcedActionState ?? _liveState;
    final isDark = GlassTheme.of(context).isDark;

    return Stack(
      alignment: Alignment.center,
      children: [
        _StageRadialGrid(isDark: isDark),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassActionButton(
              state: effectiveState,
              size: s.controlSize,
              enabled: !s.disabled,
              idleLabel: 'Publish Build',
              busyLabel: 'Publishing…',
              successLabel: 'Published',
              errorLabel: 'Failed · Retry',
              onPressed: _triggerCycle,
            ),
            const SizedBox(height: 16),
            GlassButton(
              size: GlassControlSize.sm,
              variant: GlassButtonVariant.subtle,
              onPressed: s.disabled ? null : _triggerCycle,
              child: const Text('Trigger Live Async Cycle'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ButtonGroupDemo extends StatefulWidget {
  const _ButtonGroupDemo({required this.controller});
  final GalleryController controller;

  @override
  State<_ButtonGroupDemo> createState() => _ButtonGroupDemoState();
}

class _ButtonGroupDemoState extends State<_ButtonGroupDemo> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final isDark = GlassTheme.of(context).isDark;
    final icons = [
      Icons.auto_fix_high_rounded,
      Icons.layers_rounded,
      Icons.share_rounded,
    ];
    final labels = ['Align', 'Stack', 'Share'];

    return Stack(
      alignment: Alignment.center,
      children: [
        _StageRadialGrid(isDark: isDark),
        LayoutBuilder(
          builder: (context, box) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: GlassButtonGroup(
                axis: s.groupVertical ? Axis.vertical : Axis.horizontal,
                size: s.controlSize,
                items: [
                  for (var i = 0; i < 3; i++)
                    GlassButtonGroupItem(
                      icon: box.maxWidth < 360 && !s.groupIconOnly
                          ? null
                          : icons[i],
                      label: s.groupIconOnly ? null : labels[i],
                      selected: _selected == i,
                      enabled: !(s.groupDisabledItem && i == 2),
                      onPressed: () => setState(() => _selected = i),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ButtonDemo extends StatelessWidget {
  const _ButtonDemo({required this.controller});
  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    final s = controller.inspector;
    final theme = GlassTheme.of(context);
    final isDark = theme.isDark;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 220,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _StageRadialGrid(isDark: isDark),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: GlassButton(
                  variant: s.buttonVariant,
                  size: s.controlSize == GlassControlSize.md
                      ? GlassControlSize.lg
                      : s.controlSize,
                  blurSigma: 14,
                  expanded: s.expanded,
                  leading: s.showLeadingIcon
                      ? const Icon(Icons.play_arrow_rounded, size: 22)
                      : null,
                  onPressed: s.disabled
                      ? null
                      : () => controller.toastController.show(
                          title: 'Play activated',
                          message: 'Variant: ${s.buttonVariant.name}',
                          tone: GlassTone.accent,
                        ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    child: Text(
                      'Play',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            GlassButton(
              variant: GlassButtonVariant.tinted,
              tint: theme.accent.withValues(alpha: 0.92),
              foregroundColor: _usesLiquid(context, controller)
                  ? theme.primaryInk
                  : theme.onAccent,
              onPressed: () => controller.toastController.show(
                title: 'Continue pressed',
                tone: GlassTone.accent,
              ),
              child: const Text('Continue'),
            ),
            GlassButton(
              variant: GlassButtonVariant.tinted,
              tint: (isDark ? const Color(0xFFF4F4F5) : const Color(0xFF171717))
                  .withValues(alpha: 0.92),
              foregroundColor: _usesLiquid(context, controller)
                  ? theme.primaryInk
                  : isDark ? const Color(0xFF0B0B0C) : Colors.white,
              onPressed: () => controller.toastController.show(
                title: 'Publish pressed',
                tone: GlassTone.neutral,
              ),
              child: const Text('Publish'),
            ),
            GlassButton(
              variant: GlassButtonVariant.tinted,
              tint: (isDark ? const Color(0xFFFF4245) : const Color(0xFFFF383C))
                  .withValues(alpha: 0.92),
              foregroundColor: _usesLiquid(context, controller)
                  ? theme.primaryInk
                  : Colors.white,
              onPressed: () => controller.toastController.show(
                title: 'Delete pressed',
                tone: GlassTone.danger,
              ),
              child: const Text('Delete'),
            ),
            GlassButton(
              variant: GlassButtonVariant.regular,
              onPressed: () => controller.toastController.show(
                title: 'Cancelled',
                tone: GlassTone.neutral,
              ),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ],
    );
  }
}

class _StageRadialGrid extends StatelessWidget {
  const _StageRadialGrid({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        size: const Size(520, 260),
        painter: LiquidBackdrop.present(context) ? null : _StageRadialGridPainter(isDark: isDark),
      ),
    );
  }
}

class _StageRadialGridPainter extends CustomPainter {
  const _StageRadialGridPainter({required this.isDark});
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 40.0;
    final cols = (size.width / step).floor();
    final rows = (size.height / step).floor();
    final startX = (size.width - cols * step) / 2.0;
    final startY = (size.height - rows * step) / 2.0;
    final baseColor = isDark ? Colors.white : Colors.black;

    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final dx = (c - (cols - 1) / 2.0) / (cols / 2.0);
        final dy = (r - (rows - 1) / 2.0) / (rows / 2.0);
        final dist = (dx * dx + dy * dy);
        final fade = ((1.0 - dist) / 0.55).clamp(0.0, 1.0);
        if (fade <= 0.01) {
          continue;
        }
        final x = startX + c * step;
        final y = startY + r * step;
        final paint = Paint()
          ..color = baseColor.withValues(alpha: 0.11 * fade)
          ..strokeWidth = 1.0;
        canvas.drawLine(Offset(x, y), Offset(x + step, y), paint);
        canvas.drawLine(Offset(x, y), Offset(x, y + step), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_StageRadialGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _SlideToConfirmDemo extends StatefulWidget {
  const _SlideToConfirmDemo({required this.controller});
  final GalleryController controller;

  @override
  State<_SlideToConfirmDemo> createState() => _SlideToConfirmDemoState();
}

enum _ChargeStatus { ready, paused, unlocking, released }

class _SlideToConfirmDemoState extends State<_SlideToConfirmDemo> {
  final GlobalKey _actionStackKey = GlobalKey();
  bool _paused = false;
  bool _pausePressed = false;
  _ChargeStatus _status = _ChargeStatus.ready;

  @override
  void initState() {
    super.initState();
    widget.controller.slideController.addListener(_onExternalReset);
  }

  @override
  void dispose() {
    widget.controller.slideController.removeListener(_onExternalReset);
    super.dispose();
  }

  void _onExternalReset() {
    if (!mounted) {
      return;
    }
    setState(() {
      _status = _paused ? _ChargeStatus.paused : _ChargeStatus.ready;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final theme = GlassTheme.of(context);
    final isDark = theme.isDark;
    final borderColor =
        isDark ? const Color(0x13FFFFFF) : const Color(0x14000000);
    final heroColor = isDark
        ? const Color(0xFFF4F4F5)
        : const Color(0xFF0B0B0C);

    final (statusText, statusColor, metaLine) = switch (_status) {
      _ChargeStatus.ready => (
        'Ready',
        const Color(0xFFFF6B00),
        '142 kW · 11 min left',
      ),
      _ChargeStatus.paused => (
        'Paused',
        const Color(0xFFD97706),
        'Session paused · Cable locked',
      ),
      _ChargeStatus.unlocking => (
        'Unlocking',
        const Color(0xFFFF6B00),
        'Releasing connector latch…',
      ),
      _ChargeStatus.released => (
        'Released',
        isDark ? const Color(0xFF4FD6A0) : const Color(0xFF007044),
        'Connector unlocked · Safe to remove',
      ),
    };

    final Color pillColor = _paused
        ? const Color(0xFFD97706)
        : (_pausePressed ? const Color(0xFFE65F00) : const Color(0xFFFF6B00));

    return LayoutBuilder(
      builder: (context, constraints) {
        final wideScene = constraints.maxWidth >= 560;
        final textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final narrowHighScale = !wideScene && textScale >= 1.4;
        final double controlWidth = narrowHighScale
            ? constraints.maxWidth
            : (s.slideSize == GlassSlideSize.xl ? 288.0 : 268.0);
        final GlassSlideSize effectiveSlideSize =
            (narrowHighScale && s.slideSize == GlassSlideSize.xl)
            ? GlassSlideSize.md
            : s.slideSize;

        final infoBlock = _ReadoutPlate(
          controller: widget.controller,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment:
                wideScene ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              Wrap(
                spacing: 4,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: wideScene ? WrapAlignment.start : WrapAlignment.center,
                children: [
                  Icon(Icons.bolt_rounded, size: 17, color: statusColor),
                  Text(
                    'Bay 04 · ',
                    style: TextStyle(
                      color: theme.secondaryInk,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    statusText,
                    style: TextStyle(
                      color: theme.primaryInk,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '84%',
                style: TextStyle(
                  color: heroColor,
                  fontSize: 58,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -2.2,
                  height: 1.02,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                metaLine,
                textAlign: wideScene ? TextAlign.left : TextAlign.center,
                style: TextStyle(
                  color: theme.secondaryInk.withValues(alpha: 0.78),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );

        final actionStack = SizedBox(
          key: _actionStackKey,
          width: math.min(controlWidth, constraints.maxWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Vivid warm neighbor pill casting reflected ambient tint onto
              // the dragged optical glass thumb directly below.
              Semantics(
                button: true,
                label: _paused ? 'Resume charging' : 'Pause charging',
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    onTapDown: (_) => setState(() => _pausePressed = true),
                    onTapUp: (_) => setState(() => _pausePressed = false),
                    onTapCancel: () => setState(() => _pausePressed = false),
                    onTap: () {
                      setState(() {
                        _paused = !_paused;
                        if (_status != _ChargeStatus.released &&
                            _status != _ChargeStatus.unlocking) {
                          _status = _paused
                              ? _ChargeStatus.paused
                              : _ChargeStatus.ready;
                        }
                      });
                    },
                    child: AnimatedScale(
                      scale: _pausePressed && !theme.reducedMotion ? 0.97 : 1.0,
                      duration: const Duration(milliseconds: 140),
                      curve: Curves.easeOut,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: narrowHighScale ? 72 : 86,
                        decoration: BoxDecoration(
                          color: pillColor,
                          borderRadius: GlassRadii.pillRadius,
                          boxShadow: [
                            BoxShadow(
                              color: pillColor.withValues(
                                alpha: isDark ? 0.28 : 0.24,
                              ),
                              blurRadius: isDark ? 24 : 18,
                              offset: Offset(0, isDark ? 8 : 6),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            _paused ? 'Resume' : 'Pause',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GlassSlideToConfirm(
                controller: widget.controller.slideController,
                size: effectiveSlideSize,
                showFill: s.slideShowFill,
                shimmer: s.slideShimmer,
                accentColor: theme.accent,
                confirmedColor: isDark
                    ? const Color(0xFF22C55E)
                    : const Color(0xFF15803D),
                ambientTintColor: s.slideAmbientTint ? pillColor : null,
                ambientTintAlignment: Alignment.topCenter,
                label: s.slideShowFill ? 'Slide to release' : 'Slide to unplug',
                confirmingLabel: 'Unlocking',
                confirmedLabel: 'Unplugged',
                errorLabel: 'Retry unplug',
                enabled: !s.disabled,
                onConfirmed: () async {
                  if (mounted) {
                    setState(() => _status = _ChargeStatus.unlocking);
                  }
                  if (s.slideAsyncDelay) {
                    await Future<void>.delayed(
                      const Duration(milliseconds: 1100),
                    );
                  }
                  if (s.slideSimulateError) {
                    throw StateError('Connector latch sensor busy');
                  }
                  if (mounted) {
                    setState(() => _status = _ChargeStatus.released);
                  }
                },
                onError: (err, _) {
                  if (mounted) {
                    setState(() {
                      _status = _paused
                          ? _ChargeStatus.paused
                          : _ChargeStatus.ready;
                    });
                  }
                  widget.controller.toastController.show(
                    title: 'Unlock rolled back',
                    message: err.toString(),
                    tone: GlassTone.danger,
                  );
                },
              ),
            ],
          ),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wideScene)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 40),
                      child: infoBlock,
                    ),
                  ),
                  actionStack,
                ],
              )
            else
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  infoBlock,
                  const SizedBox(height: 24),
                  actionStack,
                ],
              ),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.only(top: 14),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: borderColor)),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.center,
                children: [
                  Text(
                    'Mode:',
                    style: TextStyle(
                      color: theme.secondaryInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  _ModeOptionPill(
                    label: 'Bare Track + Rim Reflection',
                    selected: !s.slideShowFill,
                    onTap: () => widget.controller.updateInspector(
                      () => widget.controller.inspector.slideShowFill = false,
                    ),
                  ),
                  _ModeOptionPill(
                    label: 'Trailing Fill + Async',
                    selected: s.slideShowFill,
                    onTap: () => widget.controller.updateInspector(
                      () => widget.controller.inspector.slideShowFill = true,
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

class _ModeOptionPill extends StatelessWidget {
  const _ModeOptionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final isDark = theme.isDark;
    final activeBg =
        isDark ? const Color(0xFF1F2024) : const Color(0xFFFFFFFF);
    final borderColor =
        isDark ? const Color(0x1FFFFFFF) : const Color(0x18000000);

    return InkWell(
      borderRadius: GlassRadii.pillRadius,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? activeBg
              : activeBg.withValues(alpha: 0.72),
          borderRadius: GlassRadii.pillRadius,
          border: Border.all(
            color: selected ? borderColor : borderColor.withValues(alpha: 0.55),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected
                    ? theme.accent
                    : theme.secondaryInk.withValues(alpha: 0.45),
              ),
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                softWrap: true,
                style: TextStyle(
                  color: selected ? theme.primaryInk : theme.secondaryInk,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentedTabsDemo extends StatefulWidget {
  const _SegmentedTabsDemo({required this.controller});
  final GalleryController controller;

  @override
  State<_SegmentedTabsDemo> createState() => _SegmentedTabsDemoState();
}

class _SegmentedTabsDemoState extends State<_SegmentedTabsDemo> {
  int _index = 1;

  static const _ranges = [
    (label: 'Day', value: 8.4, decimals: 1, unit: 'km', note: 'Distance this day', icon: Icons.today_rounded),
    (label: 'Week', value: 52.1, decimals: 1, unit: 'km', note: 'Distance this week', icon: Icons.date_range_rounded),
    (label: 'Month', value: 214.0, decimals: 0, unit: 'km', note: 'Distance this month', icon: Icons.calendar_month_rounded),
    (label: 'Year', value: 2480.0, decimals: 0, unit: 'km', note: 'Distance this year', icon: Icons.timeline_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final theme = GlassTheme.of(context);
    final count = s.tabCount.clamp(2, 4);
    final safeIndex = _index.clamp(0, count - 1);
    final active = _ranges[safeIndex];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: active.value),
          duration: theme.reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, val, _) {
            final formatted = active.decimals == 0
                ? val.round().toString()
                : val.toStringAsFixed(1);
            return _ReadoutPlate(
              controller: widget.controller,
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          formatted,
                          style: TextStyle(
                            color: theme.primaryInk,
                            fontSize: 56,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -1.8,
                            height: 1.05,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          active.unit,
                          style: TextStyle(
                            color: theme.secondaryInk,
                            fontSize: 22,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    active.note,
                    style: TextStyle(
                      color: theme.secondaryInk,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 28),
        GlassSegmentedTabs(
          size: s.controlSize,
          expanded: s.expanded,
          enabled: !s.disabled,
          selectedIndex: safeIndex,
          onChanged: (idx) => setState(() => _index = idx),
          tabs: [
            for (var i = 0; i < count; i++)
              GlassTabItem(
                label: _ranges[i].label,
                icon: s.tabIcons ? _ranges[i].icon : null,
                enabled: !(s.tabDisabledItem && i == count - 1),
              ),
          ],
        ),
      ],
    );
  }
}

class _SwitchDemo extends StatefulWidget {
  const _SwitchDemo({required this.controller});
  final GalleryController controller;

  @override
  State<_SwitchDemo> createState() => _SwitchDemoState();
}

class _SwitchDemoState extends State<_SwitchDemo> {
  bool _value = true;

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final isDark = GlassTheme.of(context).isDark;
    return Stack(
      alignment: Alignment.center,
      children: [
        _StageRadialGrid(isDark: isDark),
        GlassSwitch(
          value: _value,
          enabled: !s.disabled,
          label: s.switchWithLabel ? 'Notifications' : null,
          onChanged: s.disabled ? null : (v) => setState(() => _value = v),
        ),
      ],
    );
  }
}

class _CheckboxDemo extends StatefulWidget {
  const _CheckboxDemo({required this.controller});
  final GalleryController controller;

  @override
  State<_CheckboxDemo> createState() => _CheckboxDemoState();
}

class _CheckboxDemoState extends State<_CheckboxDemo> {
  bool? _value = true;

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final isDark = GlassTheme.of(context).isDark;
    final effectiveValue = s.checkboxTristate ? _value : (_value ?? false);

    return Stack(
      alignment: Alignment.center,
      children: [
        _StageRadialGrid(isDark: isDark),
        GlassCheckbox(
          value: effectiveValue,
          tristate: s.checkboxTristate,
          enabled: !s.disabled,
          label: s.checkboxWithLabel ? 'Enable specular rim' : null,
          onChanged: s.disabled ? null : (v) => setState(() => _value = v),
        ),
      ],
    );
  }
}

class _SelectDemo extends StatefulWidget {
  const _SelectDemo({required this.controller});
  final GalleryController controller;

  @override
  State<_SelectDemo> createState() => _SelectDemoState();
}

class _SelectDemoState extends State<_SelectDemo> {
  String? _selected = 'impeller';

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final isDark = GlassTheme.of(context).isDark;
    return Stack(
      alignment: Alignment.center,
      children: [
        _StageRadialGrid(isDark: isDark),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: GlassSelect<String>(
            label: 'Target Runtime',
            value: _selected,
            enabled: !s.disabled,
            errorText: s.selectHasError ? 'Please select a valid target' : null,
            onChanged: s.disabled
                ? null
                : (v) => setState(() => _selected = v),
            items: [
              GlassSelectItem(
                value: 'impeller',
                label: 'Impeller Metal / Vulkan',
                leading: s.selectLeadingIcons
                    ? const Icon(Icons.bolt_rounded)
                    : null,
              ),
              GlassSelectItem(
                value: 'canvaskit',
                label: 'Web CanvasKit',
                leading: s.selectLeadingIcons
                    ? const Icon(Icons.public_rounded)
                    : null,
              ),
              GlassSelectItem(
                value: 'skia',
                label: 'Skia Desktop',
                leading: s.selectLeadingIcons
                    ? const Icon(Icons.desktop_mac_rounded)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TextFieldDemo extends StatefulWidget {
  const _TextFieldDemo({required this.controller});
  final GalleryController controller;

  @override
  State<_TextFieldDemo> createState() => _TextFieldDemoState();
}

class _TextFieldDemoState extends State<_TextFieldDemo> {
  final TextEditingController _textController = TextEditingController(
    text: 'frosted-glass-ui',
  );

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final isDark = GlassTheme.of(context).isDark;
    return Stack(
      alignment: Alignment.center,
      children: [
        _StageRadialGrid(isDark: isDark),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassTextField(
                controller: _textController,
                label: 'Workspace Alias',
                hintText: 'Enter alias…',
                helperText: 'Supports clear pill & damped shake',
                prefixIcon: s.textPrefixIcon
                    ? const Icon(Icons.alternate_email_rounded)
                    : null,
                showClearButton: s.textClearButton,
                obscureText: s.textObscure,
                enabled: !s.disabled,
                errorText: s.textHasError
                    ? 'Alias contains invalid characters'
                    : null,
              ),
              const SizedBox(height: 12),
              GlassButton(
                size: GlassControlSize.sm,
                variant: GlassButtonVariant.subtle,
                onPressed: () => widget.controller.updateInspector(() {
                  widget.controller.inspector.textHasError =
                      !widget.controller.inspector.textHasError;
                }),
                child: Text(s.textHasError ? 'Clear Error' : 'Trigger Shake'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SliderDemo extends StatefulWidget {
  const _SliderDemo({required this.controller});
  final GalleryController controller;

  @override
  State<_SliderDemo> createState() => _SliderDemoState();
}

class _SliderDemoState extends State<_SliderDemo> {
  double _value = 0.68;

  @override
  Widget build(BuildContext context) {
    final s = widget.controller.inspector;
    final theme = GlassTheme.of(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        _StageRadialGrid(isDark: theme.isDark),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ReadoutPlate(
                controller: widget.controller,
                borderRadius: GlassRadii.pillRadius,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Text(
                      'Brightness',
                      style: TextStyle(
                        color: theme.primaryInk,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${(_value * 100).round()}',
                      style: TextStyle(
                        color: theme.secondaryInk,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.dark_mode_outlined,
                    size: 17,
                    color: theme.secondaryInk,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: GlassSlider(
                      value: _value,
                      divisions: s.sliderDiscrete ? 5 : null,
                      showValueBubble: s.sliderValueBubble,
                      enabled: !s.disabled,
                      onChanged:
                          s.disabled ? null : (v) => setState(() => _value = v),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.light_mode_outlined,
                    size: 17,
                    color: theme.secondaryInk,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReadoutPlate extends StatelessWidget {
  const _ReadoutPlate({
    required this.controller,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    this.borderRadius = GlassRadii.lgRadius,
  });

  final GalleryController controller;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    if (controller.backdrop == GalleryBackdropKind.studioNeutral) {
      return child;
    }
    return GlassSurface(
      tier: GlassMaterialTier.prominent,
      blurSigma: 14,
      borderRadius: borderRadius,
      showShadow: false,
      padding: padding,
      child: child,
    );
  }
}

class _StatefulSampleTextField extends StatefulWidget {
  const _StatefulSampleTextField();

  @override
  State<_StatefulSampleTextField> createState() =>
      _StatefulSampleTextFieldState();
}

class _StatefulSampleTextFieldState extends State<_StatefulSampleTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: 'frosted-glass',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassTextField(controller: _controller);
  }
}

class _StateGrid extends StatelessWidget {
  const _StateGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 12, runSpacing: 12, children: children);
  }
}

class _StateSpecimen extends StatelessWidget {
  const _StateSpecimen({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final isDark = theme.isDark;
    final bg = LiquidBackdrop.present(context) ? Colors.transparent : isDark ? const Color(0xCC121315) : const Color(0xCCECECEE);
    final border = isDark ? const Color(0x13FFFFFF) : const Color(0x14000000);
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: GlassRadii.mdRadius,
        border: Border.all(color: border),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: theme.secondaryInk,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 10),
          CustomPaint(
            painter: LiquidBackdrop.present(context) ? null : _StateCellGridPainter(isDark: isDark),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

class _StateCellGridPainter extends CustomPainter {
  const _StateCellGridPainter({required this.isDark});
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 24.0;
    final paint = Paint()
      ..color = (isDark ? Colors.white : Colors.black).withValues(alpha: 0.055)
      ..strokeWidth = 1.0;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_StateCellGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _TierSelector extends StatelessWidget {
  const _TierSelector({required this.controller});
  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    return _InspectorChoice<GlassMaterialTier>(
      label: 'Material Tier',
      value: controller.inspector.tier,
      options: const [
        (GlassMaterialTier.subtle, 'Subtle'),
        (GlassMaterialTier.regular, 'Regular'),
        (GlassMaterialTier.prominent, 'Prominent'),
        (GlassMaterialTier.tinted, 'Tinted'),
      ],
      onChanged: (v) =>
          controller.updateInspector(() => controller.inspector.tier = v),
    );
  }
}

class _VariantSelector extends StatelessWidget {
  const _VariantSelector({required this.controller});
  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    return _InspectorChoice<GlassButtonVariant>(
      label: 'Variant',
      value: controller.inspector.buttonVariant,
      options: const [
        (GlassButtonVariant.regular, 'Regular'),
        (GlassButtonVariant.tinted, 'Tinted'),
        (GlassButtonVariant.subtle, 'Subtle'),
      ],
      onChanged: (v) => controller.updateInspector(
        () => controller.inspector.buttonVariant = v,
      ),
    );
  }
}

class _SizeSelector extends StatelessWidget {
  const _SizeSelector({required this.controller});
  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    return _InspectorChoice<GlassControlSize>(
      label: 'Control Size',
      value: controller.inspector.controlSize,
      options: const [
        (GlassControlSize.sm, 'SM'),
        (GlassControlSize.md, 'MD'),
        (GlassControlSize.lg, 'LG'),
      ],
      onChanged: (v) =>
          controller.updateInspector(() => controller.inspector.controlSize = v),
    );
  }
}

class _BlurSlider extends StatelessWidget {
  const _BlurSlider({required this.controller});
  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    if (_usesLiquid(context, controller)) return const SizedBox.shrink();
    final sigma = controller.inspector.blurSigma;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Blur Sigma',
                style: TextStyle(
                  color: theme.secondaryInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                sigma.toStringAsFixed(0),
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          GlassSlider(
            value: sigma,
            min: 0,
            max: 28,
            divisions: 14,
            labelFormatter: (v) => v.toStringAsFixed(0),
            onChanged: (v) => controller.updateInspector(
              () => controller.inspector.blurSigma = v,
            ),
          ),
        ],
      ),
    );
  }
}

class _RadiusSlider extends StatelessWidget {
  const _RadiusSlider({required this.controller});
  final GalleryController controller;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final radius = controller.inspector.borderRadius;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Corner Radius',
                style: TextStyle(
                  color: theme.secondaryInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                '${radius.round()}px',
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          GlassSlider(
            value: radius,
            min: 8,
            max: 32,
            divisions: 6,
            labelFormatter: (v) => '${v.round()}',
            onChanged: (v) => controller.updateInspector(
              () => controller.inspector.borderRadius = v,
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectorToggle extends StatelessWidget {
  const _InspectorToggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: theme.primaryInk,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          GlassSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _InspectorChoice<T> extends StatelessWidget {
  const _InspectorChoice({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: TextStyle(
              color: theme.secondaryInk,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (optValue, optLabel) in options)
                GlassButton(
                  size: GlassControlSize.sm,
                  variant: optValue == value
                      ? GlassButtonVariant.tinted
                      : GlassButtonVariant.subtle,
                  onPressed: () => onChanged(optValue),
                  child: Text(optLabel),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
