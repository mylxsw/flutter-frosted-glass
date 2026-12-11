import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:frosted_glass/frosted_glass.dart';

/// Displays dynamically generated, syntax-highlighted Dart usage code with a
/// keyboard-accessible clipboard copy button, styled after `--code` (`#F6F6F7`
/// Light / `#0D0E10` Dark).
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
    final isDark = theme.isDark;
    final codeBg = isDark ? const Color(0xFF0D0E10) : const Color(0xFFF6F6F7);
    final borderColor =
        isDark ? const Color(0x13FFFFFF) : const Color(0x14000000);
    final pillBg = isDark ? const Color(0xFF131416) : const Color(0xFFFFFFFF);

    return Container(
      decoration: BoxDecoration(
        color: codeBg,
        borderRadius: GlassRadii.mdRadius,
        border: Border.all(color: borderColor),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: pillBg,
                  borderRadius: GlassRadii.pillRadius,
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  'Dart · Live Snippet',
                  style: TextStyle(
                    color: theme.secondaryInk,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _copyCode,
                style: TextButton.styleFrom(
                  foregroundColor: _copied ? theme.accent : theme.primaryInk,
                  backgroundColor: pillBg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 34),
                  shape: RoundedRectangleBorder(
                    borderRadius: GlassRadii.pillRadius,
                    side: BorderSide(
                      color: _copied
                          ? theme.accent.withValues(alpha: 0.45)
                          : borderColor,
                    ),
                  ),
                ),
                icon: Icon(
                  _copied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 14,
                ),
                label: Text(
                  _copied ? 'Copied ✓' : 'Copy',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText.rich(
              _highlightDart(widget.code, isDark: isDark),
              style: TextStyle(
                fontFamily: 'monospace',
                fontFamilyFallback: const [
                  'Geist Mono',
                  'SF Mono',
                  'JetBrains Mono',
                  'Menlo',
                ],
                fontSize: 13,
                height: 1.55,
                color: theme.primaryInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  TextSpan _highlightDart(String source, {required bool isDark}) {
    final keywordColor =
        isDark ? const Color(0xFFF37AC2) : const Color(0xFFB4237E);
    final typeColor =
        isDark ? const Color(0xFF7CB0FF) : const Color(0xFF2463D6);
    final stringColor =
        isDark ? const Color(0xFF6FD3A3) : const Color(0xFF0A7D55);
    final numberColor =
        isDark ? const Color(0xFFF2C27B) : const Color(0xFF8A4F00);
    final commentColor =
        isDark ? const Color(0xFF7B7B85) : const Color(0xFF707078);
    final defaultColor =
        isDark ? const Color(0xFFF4F4F5) : const Color(0xFF0B0B0C);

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
            style: TextStyle(color: defaultColor),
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
          style: TextStyle(color: defaultColor),
        ),
      );
    }
    return TextSpan(children: spans);
  }
}
