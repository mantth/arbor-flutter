import 'package:flutter_highlight/flutter_highlight.dart';
import 'package:flutter_highlight/themes/atom-one-dark.dart';
import 'package:flutter_highlight/themes/github.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:markdown/markdown.dart' as md;

import '../../core/theme.dart';

class _CodeBlockBuilder extends MarkdownElementBuilder {
  _CodeBlockBuilder(this.dark);

  final bool dark;

  @override
  bool isBlockElement() => true;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    String language = '';
    if (element.children != null && element.children!.isNotEmpty) {
      final first = element.children!.first;
      if (first is md.Element) {
        final cls = first.attributes['class'] ?? '';
        if (cls.startsWith('language-')) language = cls.substring(9);
      }
    }
    final code = element.textContent.trimRight();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF0B0B0C) : const Color(0xFFF7F7F7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: HighlightView(
          code,
          language: language.isEmpty ? null : language,
          theme: dark ? atomOneDarkTheme : githubTheme,
          padding: const EdgeInsets.all(10),
          textStyle: const TextStyle(
            fontFamily: ATeamFonts.mono,
            fontFamilyFallback: ATeamFonts.monoFallback,
            fontSize: 11.5,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

class MarkdownView extends StatelessWidget {
  const MarkdownView({
    super.key,
    required this.data,
    this.selectable = true,
    this.fontSize = 13.5,
  });

  final String data;
  final bool selectable;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final c = ATeamColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return MarkdownBody(
      data: data,
      selectable: selectable,
      builders: {'pre': _CodeBlockBuilder(dark)},
      styleSheet: MarkdownStyleSheet(
        p: TextStyle(fontSize: fontSize, height: 1.55, color: c.textPrimary),
        h1: TextStyle(fontSize: fontSize + 6, fontWeight: FontWeight.w700, color: c.textPrimary),
        h2: TextStyle(fontSize: fontSize + 3, fontWeight: FontWeight.w700, color: c.textPrimary),
        h3: TextStyle(fontSize: fontSize + 1, fontWeight: FontWeight.w600, color: c.textPrimary),
        code: TextStyle(
          fontFamily: ATeamFonts.mono,
          fontFamilyFallback: ATeamFonts.monoFallback,
          fontSize: fontSize - 1.5,
          color: c.textPrimary,
          backgroundColor: c.controlBg,
        ),
        codeblockDecoration: BoxDecoration(
          color: c.controlBg,
          borderRadius: BorderRadius.circular(8),
        ),
        blockquoteDecoration: BoxDecoration(
          color: c.controlBg,
          border: Border(left: BorderSide(color: c.accent, width: 3)),
        ),
        tableBorder: TableBorder.all(color: c.border),
        tableCellsPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        a: TextStyle(color: c.accent, decoration: TextDecoration.underline),
        listBullet: TextStyle(fontSize: fontSize, color: c.textPrimary),
        blockquote: TextStyle(fontSize: fontSize - 0.5, color: c.textSecondary),
      ),
    );
  }
}
