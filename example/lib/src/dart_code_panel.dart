import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:frosted_glass/frosted_glass.dart';

/// Displays dynamically generated, syntax-highlighted Dart usage code with a
/// keyboard-accessible clipboard copy button.
class DartCodePanel extends StatefulWidget {
  const DartCodePanel({super.key, required this.code});

  final String code;

  @override
  State<DartCodePanel> createState() => _DartCodePanelState();
}

class _DartCodePanelState extends State<DartCodePanel> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) {
      return;
    }
    _resetTimer?.cancel();
    setState(() => _copied = true);
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        'Code copied to clipboard',
        Directionality.of(context),
      ),
    );
    _resetTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = GlassTheme.of(context);
    final codeBg = theme.isDark
        ? const Color(0xE60C1518)
        : const Color(0xEB122126);

    return GlassSurface(
      tier: GlassMaterialTier.regular,
      borderRadius: GlassRadii.mdRadius,
      tint: codeBg,
      showShadow: false,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const GlassBadge(
                label: 'Dart · Live Snippet',
                tone: GlassTone.accent,
              ),
              const Spacer(),
              GlassButton(
                size: GlassControlSize.sm,
                variant: _copied
                    ? GlassButtonVariant.tinted
                    : GlassButtonVariant.subtle,
                leading: Icon(
                  _copied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 15,
                ),
                onPressed: _copyCode,
                child: Text(_copied ? 'Copied ✓' : 'Copy'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText.rich(
              _highlightDart(widget.code),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontFamilyFallback: [
                  'SF Mono',
                  'JetBrains Mono',
                  'Cascadia Mono',
                  'Menlo',
                ],
                fontSize: 12.5,
                height: 1.5,
                color: Color(0xFFEEF6F5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _highlightDart(String source) {
    const keywordColor = Color(0xFF7BB3F0);
    const typeColor = Color(0xFF7AD8CD);
    const stringColor = Color(0xFFF0BA88);
    const numberColor = Color(0xFF9BE0B8);
    const commentColor = Color(0xFF7F9A98);
    const defaultColor = Color(0xFFEEF6F5);

    final pattern = RegExp(
      r"(//[^\n]*|'[^']*'|\b(?:import|package|const|final|var|void|async|await|true|false|null|return|class|extends|super|required)\b|\b[A-Z][A-Za-z0-9_]*\b|\b\d+(?:\.\d+)?\b)",
    );

    final spans = <TextSpan>[];
    var cursor = 0;

    for (final match in pattern.allMatches(source)) {
      if (match.start > cursor) {
        spans.add(
          TextSpan(
            text: source.substring(cursor, match.start),
            style: const TextStyle(color: defaultColor),
          ),
        );
      }
      final token = match.group(0)!;
      final Color color;
      if (token.startsWith('//')) {
        color = commentColor;
      } else if (token.startsWith("'")) {
        color = stringColor;
      } else if (RegExp(r'^\d').hasMatch(token)) {
        color = numberColor;
      } else if (RegExp(r'^[A-Z]').hasMatch(token)) {
        color = typeColor;
      } else {
        color = keywordColor;
      }
      spans.add(TextSpan(text: token, style: TextStyle(color: color)));
      cursor = match.end;
    }

    if (cursor < source.length) {
      spans.add(
        TextSpan(
          text: source.substring(cursor),
          style: const TextStyle(color: defaultColor),
        ),
      );
    }
    return TextSpan(children: spans);
  }
}
