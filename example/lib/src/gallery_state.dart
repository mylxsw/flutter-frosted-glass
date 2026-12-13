import 'package:flutter/material.dart';
import 'package:frosted_glass/frosted_glass.dart';

/// Available gallery backdrop presets.
enum GalleryBackdropKind {
  studioNeutral('Studio Neutral', 'Neutral'),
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
    this.slideSize = GlassSlideSize.xl,
    this.slideShowFill = false,
    this.slideShimmer = true,
    this.slideAmbientTint = true,
    this.tabCount = 4,
    this.tabIcons = false,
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
    this.badgeDot = false,
    this.badgePulse = false,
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
  GlassSlideSize slideSize;
  bool slideShowFill;
  bool slideShimmer;
  bool slideAmbientTint;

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
    slideSize = GlassSlideSize.xl;
    slideShowFill = false;
    slideShimmer = true;
    slideAmbientTint = true;
    tabCount = 4;
    tabIcons = false;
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
    badgeDot = false;
    badgePulse = false;
    badgeIcon = false;
  }
}

/// Top-level application state for the Frosted Glass Gallery.
class GalleryController extends ChangeNotifier {
  GalleryController({
    ThemeMode initialThemeMode = ThemeMode.light,
    GalleryBackdropKind initialBackdrop = GalleryBackdropKind.studioNeutral,
    String? initialRouteId,
  }) : _themeMode = initialThemeMode,
       _backdrop = initialBackdrop,
       _selectedRouteId = initialRouteId;

  ThemeMode _themeMode;
  GalleryBackdropKind _backdrop;
  bool refraction = true;
  void toggleRefraction() {
    refraction = !refraction;
    notifyListeners();
  }

  bool _reducedMotion = false;
  bool _highContrast = false;
  String? _selectedRouteId; // null => Overview (Showcase)
  String _searchQuery = '';
  int _workbenchTab = 0; // 0: Preview, 1: States, 2: Code
  final InspectorState inspector = InspectorState();
  final GlassToastController toastController = GlassToastController();
  final GlassSlideController slideController = GlassSlideController();

  ThemeMode get themeMode => _themeMode;
  GalleryBackdropKind get backdrop => _backdrop;
  bool get reducedMotion => _reducedMotion;
  bool get highContrast => _highContrast;
  String? get selectedRouteId => _selectedRouteId;
  String get searchQuery => _searchQuery;
  int get workbenchTab => _workbenchTab;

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

  void setHighContrast(bool value) {
    if (_highContrast != value) {
      _highContrast = value;
      notifyListeners();
    }
  }

  void selectRoute(String? routeId) {
    if (_selectedRouteId != routeId) {
      _selectedRouteId = routeId;
      _workbenchTab = 0;
      notifyListeners();
    }
  }

  void setSearchQuery(String value) {
    if (_searchQuery != value) {
      _searchQuery = value;
      notifyListeners();
    }
  }

  void setWorkbenchTab(int index) {
    if (_workbenchTab != index) {
      _workbenchTab = index;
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
    slideController.dispose();
    super.dispose();
  }
}
