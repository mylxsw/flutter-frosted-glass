import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frosted_glass/frosted_glass.dart';

import 'component_catalog.dart';
import 'dart_code_panel.dart';
import 'gallery_backdrop.dart';
import 'gallery_state.dart';
import 'overview_showcase.dart';

/// Calm editorial gallery shell with left component navigation, centered
/// `Preview | States | Code` stage frame, and secondary Inspector drawer/sheet.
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

  void _openInspectorSheet(BuildContext context, bool isNarrow) {
    showGlassSheet<void>(
      useRootNavigator: false,
      context: context,
      side: isNarrow ? GlassSheetSide.bottom : GlassSheetSide.trailing,
      title: Row(
        children: [
          const Expanded(child: Text('Inspector')),
          TextButton(
            onPressed: widget.controller.resetInspector,
            child: const Text('Reset'),
          ),
        ],
      ),
      builder: (_) => ListenableBuilder(
        listenable: widget.controller,
        builder: (ctx, _) => _InspectorBody(
          controller: widget.controller,
          spec: findComponentById(widget.controller.selectedRouteId),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => LayoutBuilder(
        builder: (context, outerConstraints) {
          final theme = GlassTheme.of(context);
          final isDark = theme.isDark;
          final width = outerConstraints.maxWidth.isFinite
              ? outerConstraints.maxWidth
              : MediaQuery.sizeOf(context).width;
          final isNarrow = width < 720;
          final isWide = width >= 1080;
          final borderColor = isDark
              ? const Color(0x13FFFFFF)
              : const Color(0x14000000);
          final isNeutral =
              widget.controller.backdrop == GalleryBackdropKind.studioNeutral;
          final sidebarBg = isNeutral
              ? (isDark ? const Color(0xFF08090A) : const Color(0xFFFBFBFC))
              : (isDark ? const Color(0xDB08090A) : const Color(0xDBFBFBFC));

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
                          backgroundColor: isDark
                              ? const Color(0xFF08090A)
                              : const Color(0xFFFBFBFC),
                          elevation: 0,
                          width: 280,
                          child: SafeArea(
                            child: _NavigationRail(
                              controller: widget.controller,
                              searchController: _searchController,
                              searchFocusNode: _searchFocusNode,
                              onItemSelected: () =>
                                  Navigator.of(context).maybePop(),
                            ),
                          ),
                        )
                      : null,
                  body: Builder(
                    builder: (context) {
                      final body = SafeArea(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (!isNarrow)
                              ClipRect(
                                child: isNeutral || LiquidBackdrop.present(context)
                                    ? Container(
                                        width: isWide ? 240 : 236,
                                        decoration: BoxDecoration(
                                          color: sidebarBg,
                                          border: Border(
                                            right: BorderSide(
                                              color: borderColor,
                                            ),
                                          ),
                                        ),
                                        child: _NavigationRail(
                                          controller: widget.controller,
                                          searchController: _searchController,
                                          searchFocusNode: _searchFocusNode,
                                        ),
                                      )
                                    : BackdropFilter(
                                        filter: ui.ImageFilter.blur(
                                          sigmaX: 20,
                                          sigmaY: 20,
                                          tileMode: ui.TileMode.clamp,
                                        ),
                                        child: Container(
                                          width: isWide ? 240 : 236,
                                          decoration: BoxDecoration(
                                            color: sidebarBg,
                                            border: Border(
                                              right: BorderSide(
                                                color: borderColor,
                                              ),
                                            ),
                                          ),
                                          child: _NavigationRail(
                                            controller: widget.controller,
                                            searchController: _searchController,
                                            searchFocusNode: _searchFocusNode,
                                          ),
                                        ),
                                      ),
                              ),
                            Expanded(
                              child: _CenterEditorialStage(
                                controller: widget.controller,
                                isNarrow: isNarrow,
                                onOpenDrawer: () =>
                                    _scaffoldKey.currentState?.openDrawer(),
                                onOpenInspector: () =>
                                    _openInspectorSheet(context, isNarrow),
                              ),
                            ),
                          ],
                        ),
                      );
                      return LiquidBackdrop.present(context)
                          ? body
                          : GalleryBackdrop(
                              kind: widget.controller.backdrop,
                              child: body,
                            );
                    },
                  ),
                ),
              ),
            ),
          );
        },
      ),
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
    final isDark = theme.isDark;
    final mutedBg = isDark ? const Color(0xFF131416) : const Color(0xFFF3F3F5);
    final borderColor =
        isDark ? const Color(0x13FFFFFF) : const Color(0x14000000);
    final query = controller.searchQuery.trim().toLowerCase();
    final filtered = kComponentCatalog.where((spec) {
      if (query.isEmpty) {
        return true;
      }
      return spec.name.toLowerCase().contains(query) ||
          spec.verb.toLowerCase().contains(query) ||
          spec.category.label.toLowerCase().contains(query);
    }).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Frosted Glass',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.primaryInk,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: mutedBg,
                    borderRadius: GlassRadii.pillRadius,
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    '16',
                    style: TextStyle(
                      color: theme.secondaryInk,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 36,
            decoration: BoxDecoration(
              color: mutedBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Icon(
                  Icons.search_rounded,
                  size: 16,
                  color: theme.secondaryInk,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    focusNode: searchFocusNode,
                    onChanged: controller.setSearchQuery,
                    style: TextStyle(
                      color: theme.primaryInk,
                      fontSize: 13,
                    ),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: defaultTargetPlatform == TargetPlatform.macOS
                          ? 'Filter… Cmd+K'
                          : 'Filter… Ctrl+K',
                      hintStyle: TextStyle(
                        color: theme.secondaryInk,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
                if (searchController.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      searchController.clear();
                      controller.setSearchQuery('');
                    },
                    child: Icon(
                      Icons.close_rounded,
                      size: 15,
                      color: theme.secondaryInk,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _NavRow(
            label: 'Overview Showcase',
            verb: 'All',
            selected: controller.selectedRouteId == null,
            onTap: () {
              controller.selectRoute(null);
              onItemSelected?.call();
            },
          ),
          const SizedBox(height: 6),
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
        padding: const EdgeInsets.fromLTRB(10, 14, 8, 4),
        child: Text(
          category.label,
          style: TextStyle(
            color: theme.secondaryInk,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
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
    final isDark = theme.isDark;
    final selectedBg =
        isDark ? const Color(0xFF131416) : const Color(0xFFF3F3F5);

    return Semantics(
      button: true,
      selected: selected,
      label: '$label ($verb)',
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 1),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: selected ? selectedBg : Colors.transparent,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? theme.primaryInk : theme.secondaryInk,
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                verb,
                style: TextStyle(
                  color: theme.secondaryInk.withValues(alpha: 0.72),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterEditorialStage extends StatelessWidget {
  const _CenterEditorialStage({
    required this.controller,
    required this.isNarrow,
    required this.onOpenDrawer,
    required this.onOpenInspector,
  });

  final GalleryController controller;
  final bool isNarrow;
  final VoidCallback onOpenDrawer;
  final VoidCallback onOpenInspector;

  @override
  Widget build(BuildContext context) {
    final spec = findComponentById(controller.selectedRouteId);
    final hPad = isNarrow ? 16.0 : 32.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TopUtilityBar(
          controller: controller,
          spec: spec,
          isNarrow: isNarrow,
          horizontalPadding: hPad,
          onOpenDrawer: onOpenDrawer,
          onOpenInspector: onOpenInspector,
        ),
        Expanded(
          child: SingleChildScrollView(
            key: ValueKey('stage-scroll-${spec?.id ?? 'overview'}'),
            padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: spec == null ? 980 : 860,
                ),
                child: spec == null
                    ? OverviewShowcase(controller: controller)
                    : _ComponentShowcaseFrame(
                        controller: controller,
                        spec: spec,
                        isNarrow: isNarrow,
                      ),
              ),
            ),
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
    required this.horizontalPadding,
    required this.onOpenDrawer,
    required this.onOpenInspector,
  });

  final GalleryController controller;
  final ComponentSpec? spec;
  final bool isNarrow;
  final double horizontalPadding;
  final VoidCallback onOpenDrawer;
  final VoidCallback onOpenInspector;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final isDark = controller.themeMode == ThemeMode.dark;
    final borderColor =
        isDark ? const Color(0x13FFFFFF) : const Color(0x14000000);
    final surfaceBg =
        isDark ? const Color(0xFF0D0E10) : const Color(0xFFFFFFFF);
    final mutedBg = isDark ? const Color(0xFF131416) : const Color(0xFFF3F3F5);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final Widget leftCluster = Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (isNarrow)
          _QuietPillButton(
            semanticLabel: 'Open component navigation',
            bgColor: surfaceBg,
            borderColor: borderColor,
            fgColor: theme.primaryInk,
            icon: Icons.menu_rounded,
            onTap: onOpenDrawer,
          ),
        if (spec != null)
          _QuietPillButton(
            semanticLabel: 'Back to overview',
            bgColor: surfaceBg,
            borderColor: borderColor,
            fgColor: theme.primaryInk,
            icon: Icons.grid_view_rounded,
            onTap: () => controller.selectRoute(null),
          ),
        Text(
          spec?.name ?? 'Showcase',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: theme.primaryInk,
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.25,
          ),
        ),
        if (spec != null && !isNarrow)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: mutedBg,
              borderRadius: GlassRadii.pillRadius,
              border: Border.all(color: borderColor),
            ),
            child: Text(
              spec!.category.label,
              style: TextStyle(
                color: theme.secondaryInk,
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );

    final Widget centerNavPill = _TopCenterNavPill(
      isOverview: spec == null,
      surfaceBg: surfaceBg,
      mutedBg: mutedBg,
      borderColor: borderColor,
      onSelectOverview: () => controller.selectRoute(null),
      onSelectComponents: () {
        if (spec == null) {
          controller.selectRoute(kComponentCatalog.first.id);
        }
      },
    );

    final Widget rightCluster = Wrap(
      spacing: isNarrow ? 6 : 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (controller.backdrop != GalleryBackdropKind.studioNeutral)
          _QuietPillButton(
            semanticLabel: 'Reset backdrop to Studio Neutral',
            bgColor: mutedBg,
            borderColor: borderColor,
            fgColor: theme.secondaryInk,
            icon: Icons.wallpaper_rounded,
            label: isNarrow ? null : controller.backdrop.shortLabel,
            onTap: () => controller.setBackdrop(
              GalleryBackdropKind.studioNeutral,
            ),
          ),
        _QuietPillButton(
          semanticLabel:
              isDark ? 'Switch to light theme' : 'Switch to dark theme',
          bgColor: surfaceBg,
          borderColor: borderColor,
          fgColor: theme.primaryInk,
          icon: isDark ? Icons.nights_stay_rounded : Icons.wb_sunny_rounded,
          label: isNarrow ? null : (isDark ? 'Dark' : 'Light'),
          onTap: controller.toggleTheme,
        ),
        _QuietPillButton(
          semanticLabel: 'Open inspector controls',
          bgColor: surfaceBg,
          borderColor: borderColor,
          fgColor: theme.primaryInk,
          icon: Icons.tune_rounded,
          label: isNarrow ? null : 'Inspector',
          onTap: onOpenInspector,
        ),
      ],
    );

    final isNeutral =
        controller.backdrop == GalleryBackdropKind.studioNeutral;
    final barBg = isNeutral
        ? Colors.transparent
        : (isDark ? const Color(0xD908090A) : const Color(0xD9FBFBFC));

    final titleWidget = Text(
      spec?.name ?? 'Showcase',
      maxLines: 1,
      overflow: isNarrow ? TextOverflow.visible : TextOverflow.ellipsis,
      style: TextStyle(
        color: theme.primaryInk,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.25,
      ),
    );

    final barContent = Container(
      key: const ValueKey('gallery-top-utility-bar'),
      decoration: BoxDecoration(
        color: barBg,
        border: Border(bottom: BorderSide(color: borderColor)),
      ),
      padding: EdgeInsets.symmetric(
        horizontal: isNarrow ? 12 : horizontalPadding,
        vertical: 12,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: spec == null ? 980 : 860),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (isNarrow || constraints.maxWidth < 460) {
                final leadingActions = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _QuietPillButton(
                      semanticLabel: 'Open component navigation',
                      bgColor: surfaceBg,
                      borderColor: borderColor,
                      fgColor: theme.primaryInk,
                      icon: Icons.menu_rounded,
                      onTap: onOpenDrawer,
                    ),
                    if (spec != null) ...[
                      const SizedBox(width: 6),
                      _QuietPillButton(
                        semanticLabel: 'Back to overview',
                        bgColor: surfaceBg,
                        borderColor: borderColor,
                        fgColor: theme.primaryInk,
                        icon: Icons.grid_view_rounded,
                        onTap: () => controller.selectRoute(null),
                      ),
                    ],
                  ],
                );
                if (textScale > 1.35) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [leadingActions, rightCluster],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 36,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: titleWidget,
                          ),
                        ),
                      ),
                    ],
                  );
                }
                final narrowRow = Row(
                  children: [
                    leadingActions,
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: titleWidget,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    rightCluster,
                  ],
                );
                if (constraints.maxWidth < 280) {
                  return FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(width: 340, child: narrowRow),
                  );
                }
                return narrowRow;
              }

              final useCenteredRow =
                  constraints.maxWidth >= 660 && textScale <= 1.35;
              if (useCenteredRow) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(child: leftCluster),
                        const SizedBox(width: 200),
                        rightCluster,
                      ],
                    ),
                    centerNavPill,
                  ],
                );
              }
              return SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    leftCluster,
                    centerNavPill,
                    rightCluster,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );

    if (isNeutral || LiquidBackdrop.present(context)) {
      return barContent;
    }
    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: 18,
          sigmaY: 18,
          tileMode: ui.TileMode.clamp,
        ),
        child: barContent,
      ),
    );
  }
}

class _TopCenterNavPill extends StatelessWidget {
  const _TopCenterNavPill({
    required this.isOverview,
    required this.surfaceBg,
    required this.mutedBg,
    required this.borderColor,
    required this.onSelectOverview,
    required this.onSelectComponents,
  });

  final bool isOverview;
  final Color surfaceBg;
  final Color mutedBg;
  final Color borderColor;
  final VoidCallback onSelectOverview;
  final VoidCallback onSelectComponents;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final isDark = theme.isDark;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: surfaceBg,
        borderRadius: GlassRadii.pillRadius,
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x0A000000),
            blurRadius: 8,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TopNavChip(
              label: 'Overview',
              selected: isOverview,
              activeBg: mutedBg,
              onTap: onSelectOverview,
            ),
            const SizedBox(width: 2),
            _TopNavChip(
              label: 'Components',
              selected: !isOverview,
              activeBg: mutedBg,
              onTap: onSelectComponents,
            ),
          ],
        ),
      ),
    );
  }
}

class _TopNavChip extends StatelessWidget {
  const _TopNavChip({
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        borderRadius: GlassRadii.pillRadius,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: GlassRadii.pillRadius,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? theme.primaryInk : theme.secondaryInk,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _QuietPillButton extends StatelessWidget {
  const _QuietPillButton({
    required this.bgColor,
    required this.borderColor,
    required this.fgColor,
    required this.icon,
    required this.onTap,
    this.label,
    this.semanticLabel,
  });

  final Color bgColor;
  final Color borderColor;
  final Color fgColor;
  final IconData icon;
  final String? label;
  final String? semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      child: InkWell(
        borderRadius: GlassRadii.pillRadius,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36, minWidth: 36),
          padding: EdgeInsets.symmetric(
            horizontal: label == null ? 9 : 12,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: GlassRadii.pillRadius,
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: fgColor),
              if (label != null) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fgColor,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ComponentShowcaseFrame extends StatelessWidget {
  const _ComponentShowcaseFrame({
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
    final isDark = theme.isDark;
    final isNeutral = controller.backdrop == GalleryBackdropKind.studioNeutral;
    final borderColor = isDark
        ? const Color(0x13FFFFFF)
        : const Color(0x14000000);
    final headerBarBg = isNeutral
        ? (isDark ? const Color(0xFF0D0E10) : const Color(0xFFFFFFFF))
        : (isDark ? const Color(0xDB0D0E10) : const Color(0xDBFFFFFF));
    final stageBg = isNeutral && !LiquidBackdrop.present(context)
        ? (isDark ? const Color(0xFF121315) : const Color(0xFFECECEE))
        : Colors.transparent;
    final statesBg = LiquidBackdrop.present(context) ? Colors.transparent : isNeutral
        ? (isDark ? const Color(0xFF08090A) : const Color(0xFFFBFBFC))
        : (isDark ? const Color(0x7308090A) : const Color(0x73FBFBFC));
    final mutedBg = isDark ? const Color(0xFF131416) : const Color(0xFFF3F3F5);
    final activePillBg = isDark
        ? const Color(0xFF1A1B1E)
        : const Color(0xFFFFFFFF);
    final code = spec.buildSnippet(controller.inspector);

    final headerTextBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          spec.name,
          style: TextStyle(
            color: theme.primaryInk,
            fontSize: isNarrow ? 24 : 30,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.7,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          spec.summary,
          style: TextStyle(
            color: theme.secondaryInk,
            fontSize: 15,
            height: 1.5,
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 20),
          child: isNeutral
              ? headerTextBlock
              : GlassSurface(
                  tier: GlassMaterialTier.prominent,
                  blurSigma: 18,
                  tint: isDark
                      ? const Color(0xCC08090A)
                      : const Color(0xD9FBFBFC),
                  borderRadius: GlassRadii.mdRadius,
                  showShadow: false,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  child: headerTextBlock,
                ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Lightweight hairline top bar: Preview | States | Code
              Container(
                decoration: BoxDecoration(
                  color: headerBarBg,
                  border: Border(bottom: BorderSide(color: borderColor)),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: mutedBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Wrap(
                        spacing: 2,
                        runSpacing: 2,
                        children: [
                          for (final (idx, label) in const [
                            (0, 'Preview'),
                            (1, 'States'),
                            (2, 'Code'),
                          ])
                            _FrameTabButton(
                              label: label,
                              selected: controller.workbenchTab == idx,
                              activeBg: activePillBg,
                              borderColor: borderColor,
                              onTap: () => controller.setWorkbenchTab(idx),
                            ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (LiquidBackdrop.present(context) &&
                            !theme.highContrast &&
                            controller.workbenchTab == 0)
                          _QuietPillButton(
                            semanticLabel: controller.refraction ? 'Switch to frosted fallback' : 'Enable liquid glass',
                            bgColor: activePillBg,
                            borderColor: borderColor,
                            fgColor: theme.primaryInk,
                            icon: Icons.lens_blur,
                            label: controller.refraction
                                ? 'Liquid glass'
                                : 'Frosted fallback',
                            onTap: controller.toggleRefraction,
                          ),
                        if (spec.id == 'slide-to-confirm' &&
                            controller.workbenchTab == 0) ...[
                          _QuietPillButton(
                            semanticLabel: 'Reset slider',
                            bgColor: activePillBg,
                            borderColor: borderColor,
                            fgColor: theme.primaryInk,
                            icon: Icons.refresh_rounded,
                            label: 'Reset',
                            onTap: controller.slideController.reset,
                          ),
                          if (!isNarrow) ...[
                            const SizedBox(width: 8),
                            Text(
                              '${controller.inspector.slideSize.name.toUpperCase()} · ${controller.inspector.slideShowFill ? 'Fill' : 'Bare'}',
                              style: TextStyle(
                                color: theme.secondaryInk,
                                fontSize: 11.5,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ] else if (!isNarrow &&
                            !LiquidBackdrop.present(context))
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Text(
                              '${spec.id}.dart',
                              style: TextStyle(
                                color: theme.secondaryInk,
                                fontSize: 11.5,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (controller.workbenchTab == 0)
                Container(
                  color: stageBg,
                  constraints: BoxConstraints(minHeight: isNarrow ? 300 : 376),
                  padding: EdgeInsets.symmetric(
                    horizontal: isNarrow ? 16 : 36,
                    vertical: isNarrow ? 24 : 36,
                  ),
                  child: Center(
                    child: spec.buildLivePreview(context, controller),
                  ),
                )
              else if (controller.workbenchTab == 1)
                Container(
                  color: statesBg,
                  padding: EdgeInsets.all(isNarrow ? 16 : 24),
                  child: spec.buildStatesMatrix(context, controller),
                )
              else
                Container(
                  color: headerBarBg,
                  padding: EdgeInsets.all(isNarrow ? 12 : 16),
                  child: DartCodePanel(code: code),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FrameTabButton extends StatelessWidget {
  const _FrameTabButton({
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.borderColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color activeBg;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? borderColor : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? theme.primaryInk : theme.secondaryInk,
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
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

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (spec != null) ...[
          ...spec!.buildInspector(context, controller),
          const Divider(height: 24),
        ] else ...[
          Text(
            'Overview Showcase active. Select any component to inspect its specific properties.',
            style: TextStyle(color: theme.secondaryInk, fontSize: 13),
          ),
          const Divider(height: 24),
        ],
        Text(
          'Backdrop Environment',
          style: TextStyle(
            color: theme.secondaryInk,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final kind in GalleryBackdropKind.values)
              GlassButton(
                size: GlassControlSize.sm,
                variant: controller.backdrop == kind
                    ? GlassButtonVariant.tinted
                    : GlassButtonVariant.subtle,
                onPressed: () => controller.setBackdrop(kind),
                child: Text(kind.shortLabel),
              ),
          ],
        ),
        const SizedBox(height: 16),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => controller.setReducedMotion(!controller.reducedMotion),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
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
                  semanticLabel: 'Reduced Motion',
                  onChanged: controller.setReducedMotion,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => controller.setHighContrast(!controller.highContrast),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'High Contrast',
                    style: TextStyle(
                      color: theme.primaryInk,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                GlassSwitch(
                  value: controller.highContrast,
                  semanticLabel: 'High Contrast',
                  onChanged: controller.setHighContrast,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FocusSearchIntent extends Intent {
  const _FocusSearchIntent();
}
