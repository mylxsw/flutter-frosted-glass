import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frosted_glass/frosted_glass.dart';

import 'component_catalog.dart';
import 'dart_code_panel.dart';
import 'gallery_backdrop.dart';
import 'gallery_state.dart';
import 'overview_showcase.dart';

/// Responsive 3-breakpoint studio workbench hosting the gallery navigation,
/// live stage, state preview matrix, real Dart code panel, and inspector.
class GalleryShell extends StatefulWidget {
  const GalleryShell({super.key, required this.controller});

  final GalleryController controller;

  @override
  State<GalleryShell> createState() => _GalleryShellState();
}

class _GalleryShellState extends State<GalleryShell> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _focusSearch(bool isNarrow) {
    if (isNarrow) {
      _scaffoldKey.currentState?.openDrawer();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _searchFocusNode.requestFocus();
      }
    });
  }

  void _handleEscape() {
    if (_searchController.text.isNotEmpty) {
      _searchController.clear();
      widget.controller.setSearchQuery('');
      return;
    }
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final width = MediaQuery.sizeOf(context).width;
        final isNarrow = width < 720;
        final isWide = width >= 1080;
        final isMedium = !isNarrow && !isWide;

        return Shortcuts(
          shortcuts: const <ShortcutActivator, Intent>{
            SingleActivator(LogicalKeyboardKey.keyK, meta: true):
                _FocusSearchIntent(),
            SingleActivator(LogicalKeyboardKey.keyK, control: true):
                _FocusSearchIntent(),
            SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
          },
          child: Actions(
            actions: <Type, Action<Intent>>{
              _FocusSearchIntent: CallbackAction<_FocusSearchIntent>(
                onInvoke: (_) {
                  _focusSearch(isNarrow);
                  return null;
                },
              ),
              DismissIntent: CallbackAction<DismissIntent>(
                onInvoke: (_) {
                  _handleEscape();
                  return null;
                },
              ),
            },
            child: GlassToastOverlay(
              controller: widget.controller.toastController,
              child: Scaffold(
                key: _scaffoldKey,
                backgroundColor: Colors.transparent,
                drawer: isNarrow
                    ? Drawer(
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        width: 292,
                        child: SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: _NavigationRail(
                              controller: widget.controller,
                              searchController: _searchController,
                              searchFocusNode: _searchFocusNode,
                              onItemSelected: () =>
                                  Navigator.of(context).maybePop(),
                            ),
                          ),
                        ),
                      )
                    : null,
                body: GalleryBackdrop(
                  kind: widget.controller.backdrop,
                  child: SafeArea(
                    child: Padding(
                      padding: EdgeInsets.all(isNarrow ? 12 : 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!isNarrow) ...[
                            SizedBox(
                              width: isWide ? 248 : 220,
                              child: _NavigationRail(
                                controller: widget.controller,
                                searchController: _searchController,
                                searchFocusNode: _searchFocusNode,
                              ),
                            ),
                            const SizedBox(width: 16),
                          ],
                          Expanded(
                            child: _CenterWorkbench(
                              controller: widget.controller,
                              isNarrow: isNarrow,
                              isMedium: isMedium,
                              onOpenDrawer: () =>
                                  _scaffoldKey.currentState?.openDrawer(),
                              onOpenMediumInspector: () => showGlassSheet<void>(
                                context: context,
                                side: GlassSheetSide.trailing,
                                title: const Text('Inspector'),
                                builder: (_) => ListenableBuilder(
                                  listenable: widget.controller,
                                  builder: (ctx, _) => _InspectorBody(
                                    controller: widget.controller,
                                    spec: findComponentById(
                                      widget.controller.selectedRouteId,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (isWide &&
                              widget.controller.selectedRouteId != null) ...[
                            const SizedBox(width: 16),
                            SizedBox(
                              width: 300,
                              child: _InspectorPanel(
                                controller: widget.controller,
                                spec: findComponentById(
                                  widget.controller.selectedRouteId,
                                )!,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NavigationRail extends StatelessWidget {
  const _NavigationRail({
    required this.controller,
    required this.searchController,
    required this.searchFocusNode,
    this.onItemSelected,
  });

  final GalleryController controller;
  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final VoidCallback? onItemSelected;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final query = controller.searchQuery.trim().toLowerCase();
    final filtered = kComponentCatalog.where((spec) {
      if (query.isEmpty) {
        return true;
      }
      return spec.name.toLowerCase().contains(query) ||
          spec.verb.toLowerCase().contains(query) ||
          spec.category.label.toLowerCase().contains(query);
    }).toList();

    return GlassSurface(
      tier: GlassMaterialTier.regular,
      borderRadius: GlassRadii.lgRadius,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Frosted Glass',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: theme.primaryInk,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const GlassBadge(label: '16', tone: GlassTone.accent),
            ],
          ),
          const SizedBox(height: 10),
          GlassTextField(
            controller: searchController,
            focusNode: searchFocusNode,
            hintText: defaultTargetPlatform == TargetPlatform.macOS
                ? 'Filter…  Cmd+K'
                : 'Filter…  Ctrl+K',
            prefixIcon: const Icon(Icons.search_rounded),
            onChanged: controller.setSearchQuery,
          ),
          const SizedBox(height: 10),
          _NavRow(
            label: 'Overview Showcase',
            verb: 'All',
            selected: controller.selectedRouteId == null,
            onTap: () {
              controller.selectRoute(null);
              onItemSelected?.call();
            },
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              children: [
                for (final category in ComponentCategory.values)
                  ..._buildCategorySection(context, theme, category, filtered),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'No matching components',
                      style: TextStyle(color: theme.secondaryInk, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCategorySection(
    BuildContext context,
    GlassThemeData theme,
    ComponentCategory category,
    List<ComponentSpec> filtered,
  ) {
    final items = filtered.where((s) => s.category == category).toList();
    if (items.isEmpty) {
      return const [];
    }
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
        child: Text(
          category.label.toUpperCase(),
          style: TextStyle(
            color: theme.secondaryInk,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
          ),
        ),
      ),
      for (final item in items)
        _NavRow(
          label: item.name,
          verb: item.verb,
          selected: controller.selectedRouteId == item.id,
          onTap: () {
            controller.selectRoute(item.id);
            onItemSelected?.call();
          },
        ),
    ];
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.label,
    required this.verb,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String verb;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);

    return Semantics(
      button: true,
      selected: selected,
      label: '$label ($verb)',
      child: InkWell(
        borderRadius: GlassRadii.smRadius,
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: GlassRadii.smRadius,
            color: selected
                ? theme.accent.withValues(alpha: theme.isDark ? 0.28 : 0.88)
                : Colors.transparent,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected
                        ? (theme.isDark ? theme.primaryInk : theme.onAccent)
                        : theme.primaryInk,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                verb,
                style: TextStyle(
                  color: selected
                      ? (theme.isDark
                            ? theme.accent
                            : theme.onAccent.withValues(alpha: 0.85))
                      : theme.secondaryInk,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterWorkbench extends StatelessWidget {
  const _CenterWorkbench({
    required this.controller,
    required this.isNarrow,
    required this.isMedium,
    required this.onOpenDrawer,
    required this.onOpenMediumInspector,
  });

  final GalleryController controller;
  final bool isNarrow;
  final bool isMedium;
  final VoidCallback onOpenDrawer;
  final VoidCallback onOpenMediumInspector;

  @override
  Widget build(BuildContext context) {
    final spec = findComponentById(controller.selectedRouteId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TopUtilityBar(
          controller: controller,
          spec: spec,
          isNarrow: isNarrow,
          isMedium: isMedium,
          onOpenDrawer: onOpenDrawer,
          onOpenMediumInspector: onOpenMediumInspector,
        ),
        const SizedBox(height: 12),
        Expanded(
          child: spec == null
              ? OverviewShowcase(controller: controller)
              : _ComponentWorkbenchBody(
                  controller: controller,
                  spec: spec,
                  isNarrow: isNarrow,
                ),
        ),
      ],
    );
  }
}

class _TopUtilityBar extends StatelessWidget {
  const _TopUtilityBar({
    required this.controller,
    required this.spec,
    required this.isNarrow,
    required this.isMedium,
    required this.onOpenDrawer,
    required this.onOpenMediumInspector,
  });

  final GalleryController controller;
  final ComponentSpec? spec;
  final bool isNarrow;
  final bool isMedium;
  final VoidCallback onOpenDrawer;
  final VoidCallback onOpenMediumInspector;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final isDark = controller.themeMode == ThemeMode.dark;

    return GlassSurface(
      tier: GlassMaterialTier.regular,
      borderRadius: GlassRadii.mdRadius,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (isNarrow)
                GlassButton(
                  size: GlassControlSize.sm,
                  variant: GlassButtonVariant.subtle,
                  semanticLabel: 'Open component navigation',
                  onPressed: onOpenDrawer,
                  child: const Icon(Icons.menu_rounded, size: 18),
                ),
              if (spec != null)
                GlassButton(
                  size: GlassControlSize.sm,
                  variant: GlassButtonVariant.subtle,
                  semanticLabel: 'Back to overview',
                  onPressed: () => controller.selectRoute(null),
                  child: const Icon(Icons.grid_view_rounded, size: 16),
                ),
              Text(
                spec?.name ?? 'Showcase',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (spec != null && !isNarrow)
                GlassBadge(
                  label: spec!.verb.toUpperCase(),
                  tone: GlassTone.accent,
                ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!isNarrow)
                GlassSegmentedTabs(
                  size: GlassControlSize.sm,
                  selectedIndex: controller.backdrop.index,
                  onChanged: (idx) =>
                      controller.setBackdrop(GalleryBackdropKind.values[idx]),
                  tabs: [
                    for (final kind in GalleryBackdropKind.values)
                      GlassTabItem(label: kind.shortLabel),
                  ],
                )
              else
                GlassButton(
                  size: GlassControlSize.sm,
                  variant: GlassButtonVariant.subtle,
                  leading: const Icon(Icons.wallpaper_rounded, size: 16),
                  onPressed: () {
                    final next =
                        (controller.backdrop.index + 1) %
                        GalleryBackdropKind.values.length;
                    controller.setBackdrop(GalleryBackdropKind.values[next]);
                  },
                  child: Text(controller.backdrop.shortLabel),
                ),
              GlassButton(
                size: GlassControlSize.sm,
                variant: GlassButtonVariant.subtle,
                semanticLabel: isDark ? 'Switch to light theme' : 'Switch to dark theme',
                leading: Icon(
                  isDark ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded,
                  size: 16,
                ),
                onPressed: controller.toggleTheme,
                child: Text(isDark ? 'Dark' : 'Light'),
              ),
              GlassButton(
                size: GlassControlSize.sm,
                variant: controller.reducedMotion
                    ? GlassButtonVariant.tinted
                    : GlassButtonVariant.subtle,
                semanticLabel: 'Toggle reduced motion',
                leading: const Icon(Icons.motion_photos_paused_rounded, size: 16),
                onPressed: () =>
                    controller.setReducedMotion(!controller.reducedMotion),
                child: Text(isNarrow ? 'Motion' : (controller.reducedMotion ? 'Reduced' : 'Motion')),
              ),
              if (isMedium && spec != null)
                GlassButton(
                  size: GlassControlSize.sm,
                  variant: GlassButtonVariant.tinted,
                  leading: const Icon(Icons.tune_rounded, size: 16),
                  onPressed: onOpenMediumInspector,
                  child: const Text('Inspect'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComponentWorkbenchBody extends StatelessWidget {
  const _ComponentWorkbenchBody({
    required this.controller,
    required this.spec,
    required this.isNarrow,
  });

  final GalleryController controller;
  final ComponentSpec spec;
  final bool isNarrow;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final code = spec.buildSnippet(controller.inspector);

    final stageCard = Container(
      constraints: BoxConstraints(
        minHeight: isNarrow ? 250 : 280,
        maxHeight: isNarrow ? 340 : 400,
      ),
      decoration: BoxDecoration(
        borderRadius: GlassRadii.lgRadius,
        border: Border.all(
          color: Colors.white.withValues(alpha: theme.isDark ? 0.18 : 0.45),
        ),
        color: Colors.white.withValues(alpha: theme.isDark ? 0.04 : 0.08),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 14,
            top: 12,
            child: IgnorePointer(
              child: Text(
                'LIVE INTERACTIVE STAGE · ${controller.backdrop.label.toUpperCase()}',
                style: TextStyle(
                  color: theme.isDark
                      ? Colors.white.withValues(alpha: 0.72)
                      : const Color(0xFF122321).withValues(alpha: 0.78),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 34, 12, 12),
            child: spec.buildLivePreview(context, controller),
          ),
        ],
      ),
    );

    if (isNarrow) {
      return ListView(
        children: [
          stageCard,
          const SizedBox(height: 12),
          GlassSurface(
            tier: GlassMaterialTier.prominent,
            borderRadius: GlassRadii.lgRadius,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                GlassSegmentedTabs(
                  size: GlassControlSize.sm,
                  expanded: true,
                  selectedIndex: controller.narrowPanelTab,
                  onChanged: controller.setNarrowPanelTab,
                  tabs: const [
                    GlassTabItem(label: 'Controls'),
                    GlassTabItem(label: 'States'),
                    GlassTabItem(label: 'Dart Code'),
                  ],
                ),
                const SizedBox(height: 12),
                switch (controller.narrowPanelTab) {
                  0 => _InspectorBody(controller: controller, spec: spec),
                  1 => spec.buildStatesMatrix(context, controller),
                  _ => DartCodePanel(code: code),
                },
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 6, child: stageCard),
        const SizedBox(height: 12),
        Expanded(
          flex: 5,
          child: GlassSurface(
            tier: GlassMaterialTier.prominent,
            borderRadius: GlassRadii.lgRadius,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    GlassSegmentedTabs(
                      size: GlassControlSize.sm,
                      selectedIndex: controller.bottomDockTab,
                      onChanged: controller.setBottomDockTab,
                      tabs: const [
                        GlassTabItem(
                          label: 'States',
                          icon: Icons.grid_on_rounded,
                        ),
                        GlassTabItem(
                          label: 'Dart Code',
                          icon: Icons.code_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        spec.summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.secondaryInk,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: controller.bottomDockTab == 0
                        ? spec.buildStatesMatrix(context, controller)
                        : DartCodePanel(code: code),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InspectorPanel extends StatelessWidget {
  const _InspectorPanel({required this.controller, required this.spec});

  final GalleryController controller;
  final ComponentSpec spec;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    return GlassSurface(
      tier: GlassMaterialTier.regular,
      borderRadius: GlassRadii.lgRadius,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Inspector',
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              GlassButton(
                size: GlassControlSize.sm,
                variant: GlassButtonVariant.subtle,
                onPressed: controller.resetInspector,
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: SingleChildScrollView(
              child: _InspectorBody(controller: controller, spec: spec),
            ),
          ),
        ],
      ),
    );
  }
}

class _InspectorBody extends StatelessWidget {
  const _InspectorBody({required this.controller, required this.spec});

  final GalleryController controller;
  final ComponentSpec? spec;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    if (spec == null) {
      return Text(
        'Select any component to configure live options.',
        style: TextStyle(color: theme.secondaryInk, fontSize: 13),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...spec!.buildInspector(context, controller),
        const Divider(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(
                'Reduced Motion',
                style: TextStyle(
                  color: theme.primaryInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            GlassSwitch(
              value: controller.reducedMotion,
              onChanged: controller.setReducedMotion,
            ),
          ],
        ),
      ],
    );
  }
}

class _FocusSearchIntent extends Intent {
  const _FocusSearchIntent();
}
