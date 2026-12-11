import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

/// Available gallery backdrop presets.
enum GalleryBackdropKind {
  coastalMesh('Coastal Mesh', 'Static'),
  driftAurora('Drift Aurora', 'Aurora'),
  editorialPattern('Editorial Pattern', 'Mosaic'),
  studioMatte('Studio Matte', 'Matte');

  const GalleryBackdropKind(this.label, this.shortLabel);
  final String label;
  final String shortLabel;

  bool get isAnimated => this == driftAurora;
}

/// Component navigation categories matching the design spec.
enum ComponentCategory {
  surfaces('Surfaces'),
  actions('Actions'),
  selection('Selection'),
  inputs('Inputs'),
  overlays('Overlays');

  const ComponentCategory(this.label);
  final String label;
}

/// Mutable per-gallery inspector settings shared across component workbenches.
class InspectorState {
  InspectorState({
    this.tier = GlassMaterialTier.regular,
    this.blurSigma = 16,
    this.borderRadius = 24,
    this.showSpecularRim = true,
    this.disabled = false,
    this.selected = false,
    this.interactive = true,
    this.dragSurface = true,
    this.buttonVariant = GlassButtonVariant.regular,
    this.controlSize = GlassControlSize.md,
    this.showLeadingIcon = true,
    this.expanded = false,
    this.actionOutcomeSuccess = true,
    this.forcedActionState,
    this.groupVertical = false,
    this.groupIconOnly = false,
    this.groupDisabledItem = false,
    this.slideAsyncDelay = true,
    this.slideSimulateError = false,
    this.tabCount = 3,
    this.tabIcons = true,
    this.tabDisabledItem = false,
    this.switchWithLabel = true,
    this.checkboxTristate = false,
    this.checkboxWithLabel = true,
    this.selectHasError = false,
    this.selectLeadingIcons = true,
    this.textHasError = false,
    this.textObscure = false,
    this.textClearButton = true,
    this.textPrefixIcon = true,
    this.sliderDiscrete = false,
    this.sliderValueBubble = true,
    this.badgeTone = GlassTone.accent,
    this.badgeDot = true,
    this.badgePulse = true,
    this.badgeIcon = false,
  });

  GlassMaterialTier tier;
  double blurSigma;
  double borderRadius;
  bool showSpecularRim;
  bool disabled;
  bool selected;
  bool interactive;
  bool dragSurface;

  GlassButtonVariant buttonVariant;
  GlassControlSize controlSize;
  bool showLeadingIcon;
  bool expanded;

  bool actionOutcomeSuccess;
  GlassActionState? forcedActionState;

  bool groupVertical;
  bool groupIconOnly;
  bool groupDisabledItem;

  bool slideAsyncDelay;
  bool slideSimulateError;

  int tabCount;
  bool tabIcons;
  bool tabDisabledItem;

  bool switchWithLabel;
  bool checkboxTristate;
  bool checkboxWithLabel;

  bool selectHasError;
  bool selectLeadingIcons;

  bool textHasError;
  bool textObscure;
  bool textClearButton;
  bool textPrefixIcon;

  bool sliderDiscrete;
  bool sliderValueBubble;

  GlassTone badgeTone;
  bool badgeDot;
  bool badgePulse;
  bool badgeIcon;

  void reset() {
    tier = GlassMaterialTier.regular;
    blurSigma = 16;
    borderRadius = 24;
    showSpecularRim = true;
    disabled = false;
    selected = false;
    interactive = true;
    dragSurface = true;
    buttonVariant = GlassButtonVariant.regular;
    controlSize = GlassControlSize.md;
    showLeadingIcon = true;
    expanded = false;
    actionOutcomeSuccess = true;
    forcedActionState = null;
    groupVertical = false;
    groupIconOnly = false;
    groupDisabledItem = false;
    slideAsyncDelay = true;
    slideSimulateError = false;
    tabCount = 3;
    tabIcons = true;
    tabDisabledItem = false;
    switchWithLabel = true;
    checkboxTristate = false;
    checkboxWithLabel = true;
    selectHasError = false;
    selectLeadingIcons = true;
    textHasError = false;
    textObscure = false;
    textClearButton = true;
    textPrefixIcon = true;
    sliderDiscrete = false;
    sliderValueBubble = true;
    badgeTone = GlassTone.accent;
    badgeDot = true;
    badgePulse = true;
    badgeIcon = false;
  }
}

/// Top-level application state for the Frosted Glass Gallery.
class GalleryController extends ChangeNotifier {
  GalleryController({
    ThemeMode initialThemeMode = ThemeMode.light,
    GalleryBackdropKind initialBackdrop = GalleryBackdropKind.coastalMesh,
    String? initialRouteId,
  }) : _themeMode = initialThemeMode,
       _backdrop = initialBackdrop,
       _selectedRouteId = initialRouteId;

  ThemeMode _themeMode;
  GalleryBackdropKind _backdrop;
  bool _reducedMotion = false;
  String? _selectedRouteId; // null => Overview (Showcase)
  String _searchQuery = '';
  int _bottomDockTab = 0; // 0: States, 1: Dart Code
  int _narrowPanelTab = 0; // 0: Controls, 1: States, 2: Dart Code
  final InspectorState inspector = InspectorState();
  final GlassToastController toastController = GlassToastController();

  ThemeMode get themeMode => _themeMode;
  GalleryBackdropKind get backdrop => _backdrop;
  bool get reducedMotion => _reducedMotion;
  String? get selectedRouteId => _selectedRouteId;
  String get searchQuery => _searchQuery;
  int get bottomDockTab => _bottomDockTab;
  int get narrowPanelTab => _narrowPanelTab;

  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
  }

  void setBackdrop(GalleryBackdropKind kind) {
    if (_backdrop != kind) {
      _backdrop = kind;
      notifyListeners();
    }
  }

  void setReducedMotion(bool value) {
    if (_reducedMotion != value) {
      _reducedMotion = value;
      notifyListeners();
    }
  }

  void selectRoute(String? routeId) {
    if (_selectedRouteId != routeId) {
      _selectedRouteId = routeId;
      notifyListeners();
    }
  }

  void setSearchQuery(String value) {
    if (_searchQuery != value) {
      _searchQuery = value;
      notifyListeners();
    }
  }

  void setBottomDockTab(int index) {
    if (_bottomDockTab != index) {
      _bottomDockTab = index;
      notifyListeners();
    }
  }

  void setNarrowPanelTab(int index) {
    if (_narrowPanelTab != index) {
      _narrowPanelTab = index;
      notifyListeners();
    }
  }

  void updateInspector(VoidCallback mutate) {
    mutate();
    notifyListeners();
  }

  void resetInspector() {
    inspector.reset();
    notifyListeners();
  }

  @override
  void dispose() {
    toastController.dispose();
    super.dispose();
  }
}
