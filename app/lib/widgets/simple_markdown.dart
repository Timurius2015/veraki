import 'package:flutter/material.dart';
import '../theme/veraki_theme.dart';

/// Lightweight, selectable Markdown renderer tailored for clean AI responses.
class SimpleMarkdown extends StatelessWidget {
  final String text;
  final TextStyle? baseStyle;

  const SimpleMarkdown({super.key, required this.text, this.baseStyle});

  @override
  Widget build(BuildContext context) {
    final defaultStyle = baseStyle ??
        TextStyle(
          color: context.vkInk,
          fontSize: 15,
          height: 1.58,
          letterSpacing: -0.05,
        );

    final blocks = _parseBlocks(text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < blocks.length; i++) ...[
          blocks[i].build(context, defaultStyle),
          if (i < blocks.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  List<_MdBlock> _parseBlocks(String input) {
    final lines = input.replaceAll('\r\n', '\n').split('\n');
    final blocks = <_MdBlock>[];
    int i = 0;

    while (i < lines.length) {
      final line = lines[i];
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        i++;
        continue;
      }

      // Fenced code block
      if (trimmed.startsWith('```')) {
        final buf = StringBuffer();
        i++;
        while (i < lines.length && !lines[i].trim().startsWith('```')) {
          buf.writeln(lines[i]);
          i++;
        }
        i++; // skip closing fence
        blocks.add(_CodeBlock(buf.toString().trimRight()));
        continue;
      }

      // Heading
      if (trimmed.startsWith('### ')) {
        blocks.add(_HeadingBlock(trimmed.substring(4), 3));
        i++;
        continue;
      }
      if (trimmed.startsWith('## ')) {
        blocks.add(_HeadingBlock(trimmed.substring(3), 2));
        i++;
        continue;
      }
      if (trimmed.startsWith('# ')) {
        blocks.add(_HeadingBlock(trimmed.substring(2), 1));
        i++;
        continue;
      }

      // List block (unordered or numbered)
      if (_isListLine(trimmed)) {
        final items = <({String marker, String text})>[];
        while (i < lines.length && _isListLine(lines[i].trim())) {
          final l = lines[i].trim();
          final numMatch = RegExp(r'^(\d+\.)\s+(.*)$').firstMatch(l);
          if (numMatch != null) {
            items.add((marker: numMatch.group(1)!, text: numMatch.group(2)!));
          } else {
            items.add((marker: '•', text: l.substring(2).trim()));
          }
          i++;
        }
        blocks.add(_ListBlock(items));
        continue;
      }

      // Paragraph
      final para = StringBuffer(trimmed);
      i++;
      while (i < lines.length) {
        final next = lines[i].trim();
        if (next.isEmpty ||
            next.startsWith('```') ||
            next.startsWith('#') ||
            _isListLine(next)) {
          break;
        }
        para.write(' $next');
        i++;
      }
      blocks.add(_ParagraphBlock(para.toString()));
    }

    return blocks;
  }

  bool _isListLine(String trimmed) =>
      trimmed.startsWith('- ') ||
      trimmed.startsWith('* ') ||
      trimmed.startsWith('• ') ||
      RegExp(r'^\d+\.\s+').hasMatch(trimmed);
}

List<InlineSpan> _parseInline(
  String text,
  TextStyle base,
  Color codeBg,
  Color codeFg,
) {
  final spans = <InlineSpan>[];
  final regex = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`|\*[^*]+\*)');
  int cursor = 0;

  for (final match in regex.allMatches(text)) {
    if (match.start > cursor) {
      spans.add(TextSpan(text: text.substring(cursor, match.start), style: base));
    }
    final token = match.group(0)!;
    if (token.startsWith('**') && token.endsWith('**')) {
      spans.add(TextSpan(
        text: token.substring(2, token.length - 2),
        style: base.copyWith(fontWeight: FontWeight.w700),
      ));
    } else if (token.startsWith('`') && token.endsWith('`')) {
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
          decoration: BoxDecoration(
            color: codeBg,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            token.substring(1, token.length - 1),
            style: base.copyWith(
              fontFamily: 'monospace',
              fontSize: (base.fontSize ?? 15) * 0.88,
              color: codeFg,
            ),
          ),
        ),
      ));
    } else if (token.startsWith('*') && token.endsWith('*')) {
      spans.add(TextSpan(
        text: token.substring(1, token.length - 1),
        style: base.copyWith(fontStyle: FontStyle.italic),
      ));
    }
    cursor = match.end;
  }

  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor), style: base));
  }
  return spans;
}

abstract class _MdBlock {
  Widget build(BuildContext context, TextStyle base);
}

class _ParagraphBlock extends _MdBlock {
  final String text;
  _ParagraphBlock(this.text);

  @override
  Widget build(BuildContext context, TextStyle base) {
    return SelectableText.rich(
      TextSpan(
        children: _parseInline(text, base, context.vkSubtle, context.vkAccentInk),
      ),
    );
  }
}

class _HeadingBlock extends _MdBlock {
  final String text;
  final int level;
  _HeadingBlock(this.text, this.level);

  @override
  Widget build(BuildContext context, TextStyle base) {
    final size = level == 1 ? 20.0 : level == 2 ? 17.5 : 15.5;
    return SelectableText(
      text,
      style: base.copyWith(
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.25,
      ),
    );
  }
}

class _ListBlock extends _MdBlock {
  final List<({String marker, String text})> items;
  _ListBlock(this.items);

  @override
  Widget build(BuildContext context, TextStyle base) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < items.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == items.length - 1 ? 0 : 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    items[i].marker,
                    style: base.copyWith(
                      fontWeight: FontWeight.w600,
                      color: context.vkAccent,
                    ),
                  ),
                ),
                Expanded(
                  child: SelectableText.rich(
                    TextSpan(
                      children: _parseInline(
                        items[i].text,
                        base,
                        context.vkSubtle,
                        context.vkAccentInk,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _CodeBlock extends _MdBlock {
  final String code;
  _CodeBlock(this.code);

  @override
  Widget build(BuildContext context, TextStyle base) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.isDark ? const Color(0xFF0B0D11) : const Color(0xFFF0EFEA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.vkBorder),
      ),
      child: SelectableText(
        code,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          height: 1.5,
          color: context.vkInk,
        ),
      ),
    );
  }
}
