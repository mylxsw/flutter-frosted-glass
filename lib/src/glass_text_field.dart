import 'package:flutter/material.dart';

import 'glass_motion.dart';
import 'glass_surface.dart';
import 'glass_theme.dart';
import 'liquid_backdrop.dart';

/// A frosted-glass text input field with animated focus rim, morphing clear
/// button, optional password masking, and damped error-shake feedback.
class GlassTextField extends StatefulWidget {
  const GlassTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.showClearButton = true,
    this.obscureText = false,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.semanticLabel,
    this.useBackdropGroup = false,
    this.borderRadius,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final Widget? prefixIcon;
  final bool showClearButton;
  final bool obscureText;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final String? semanticLabel;
  final bool useBackdropGroup;
  final BorderRadiusGeometry? borderRadius;

  @override
  State<GlassTextField> createState() => _GlassTextFieldState();
}

class _GlassTextFieldState extends State<GlassTextField>
    with SingleTickerProviderStateMixin {
  TextEditingController? _ownedController;
  FocusNode? _ownedFocusNode;
  late final AnimationController _shakeController;
  bool _focused = false;
  bool _hasText = false;

  TextEditingController get _controller =>
      widget.controller ?? _ownedController!;
  FocusNode get _focusNode => widget.focusNode ?? _ownedFocusNode!;

  @override
  void initState() {
    super.initState();
    if (widget.controller == null) {
      _ownedController = TextEditingController();
    }
    if (widget.focusNode == null) {
      _ownedFocusNode = FocusNode();
    }
    _hasText = _controller.text.isNotEmpty;
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
    _shakeController = AnimationController(
      vsync: this,
      duration: GlassMotion.errorShakeDuration,
    );
  }

  @override
  void didUpdateWidget(GlassTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onTextChanged);
      if (widget.controller == null && _ownedController == null) {
        _ownedController = TextEditingController();
      }
      _controller.addListener(_onTextChanged);
      _hasText = _controller.text.isNotEmpty;
    }
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode?.removeListener(_onFocusChanged);
      if (widget.focusNode == null && _ownedFocusNode == null) {
        _ownedFocusNode = FocusNode();
      }
      _focusNode.addListener(_onFocusChanged);
      _focused = _focusNode.hasFocus;
    }
    final hadError =
        oldWidget.errorText != null && oldWidget.errorText!.isNotEmpty;
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    if (!hadError && hasError && !GlassMotion.shouldReduceMotion(context)) {
      _shakeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _focusNode.removeListener(_onFocusChanged);
    _ownedController?.dispose();
    _ownedFocusNode?.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final nextHasText = _controller.text.isNotEmpty;
    if (nextHasText != _hasText) {
      setState(() => _hasText = nextHasText);
    }
  }

  void _onFocusChanged() {
    if (_focused != _focusNode.hasFocus) {
      setState(() => _focused = _focusNode.hasFocus);
    }
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final borderColor = hasError
        ? theme.danger
        : _focused && widget.enabled
        ? theme.accent
        : null;

    final resolvedRadius =
        widget.borderRadius ??
        (widget.maxLines > 1
            ? const BorderRadius.all(Radius.circular(16))
            : GlassRadii.pillRadius);

    final well = GlassSurface(
      lensDepth: _focused ? 1.15 : .65,
      tier: GlassMaterialTier.regular,
      borderRadius: resolvedRadius,
      borderColor: borderColor,
      useBackdropGroup: widget.useBackdropGroup,
      tint: widget.enabled
          ? (theme.isDark ? const Color(0xB3171717) : const Color(0xB3FFFFFF))
          : (theme.isDark ? const Color(0x59171717) : const Color(0x66FFFFFF)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Row(
            crossAxisAlignment: widget.maxLines > 1
                ? CrossAxisAlignment.start
                : CrossAxisAlignment.center,
            children: [
              if (widget.prefixIcon != null) ...[
                Padding(
                  padding: EdgeInsets.only(top: widget.maxLines > 1 ? 8 : 0),
                  child: IconTheme.merge(
                    data: IconThemeData(
                      size: 18,
                      color: widget.enabled
                          ? (_focused ? theme.accent : theme.secondaryInk)
                          : theme.disabledInk,
                    ),
                    child: widget.prefixIcon!,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Semantics(
                  textField: true,
                  enabled: widget.enabled,
                  label:
                      widget.semanticLabel ?? widget.label ?? widget.hintText,
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: widget.enabled,
                    obscureText: widget.obscureText,
                    keyboardType: widget.keyboardType,
                    textInputAction: widget.textInputAction,
                    maxLines: widget.obscureText ? 1 : widget.maxLines,
                    onChanged: widget.onChanged,
                    onSubmitted: widget.onSubmitted,
                    cursorColor: theme.accent,
                    style: TextStyle(
                      color: widget.enabled
                          ? theme.primaryInk
                          : theme.disabledInk,
                      fontSize: 14,
                      height: 1.4,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      hintText: widget.hintText,
                      hintStyle: TextStyle(
                        color: widget.enabled
                            ? theme.secondaryInk.withValues(alpha: 0.72)
                            : theme.disabledInk,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.showClearButton && widget.enabled)
                AnimatedScale(
                  scale: _hasText ? 1.0 : 0.6,
                  duration: theme.reducedMotion
                      ? GlassMotion.reducedDuration
                      : const Duration(milliseconds: 160),
                  curve: Curves.easeOutBack,
                  child: AnimatedOpacity(
                    opacity: _hasText ? 1.0 : 0.0,
                    duration: GlassMotion.reducedDuration,
                    child: IgnorePointer(
                      ignoring: !_hasText,
                      child: Semantics(
                        button: true,
                        label: 'Clear text',
                        child: InkWell(
                          borderRadius: GlassRadii.pillRadius,
                          onTap: _clear,
                          child: Builder(
                            builder: (context) {
                              final clear = Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: theme.secondaryInk.withValues(
                                    alpha: 0.16,
                                  ),
                                ),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 15,
                                  color: theme.primaryInk,
                                ),
                              );
                              if (theme.highContrast || !_hasText) return clear;
                              return LiquidLens.wrap(
                                context,
                                clear,
                                const LensLight(press: .45),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    final animatedWell = AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final dx = theme.reducedMotion
            ? 0.0
            : GlassMotion.errorShakeOffset(_shakeController.value);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: well,
    );

    final caption = hasError ? widget.errorText : widget.helperText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label != null) ...[
          Text(
            widget.label!,
            style: TextStyle(
              color: widget.enabled ? theme.primaryInk : theme.disabledInk,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        animatedWell,
        AnimatedSize(
          duration: theme.reducedMotion
              ? GlassMotion.reducedDuration
              : const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          alignment: Alignment.topLeft,
          child: caption == null || caption.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Semantics(
                    liveRegion: hasError,
                    child: Text(
                      caption,
                      style: TextStyle(
                        color: hasError ? theme.danger : theme.secondaryInk,
                        fontSize: 12,
                        fontWeight: hasError
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
