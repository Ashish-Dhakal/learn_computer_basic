import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/content.dart';
import '../theme.dart';

/// Renders a list of content blocks in order.
class ContentBlocks extends StatelessWidget {
  final List<ContentBlock> blocks;
  const ContentBlocks({super.key, required this.blocks});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in blocks) ...[
          _buildBlock(block),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _buildBlock(ContentBlock block) {
    return switch (block) {
      ParagraphBlock(:final text) => _Paragraph(text: text),
      HeadingBlock(:final text) => Text(
          text,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ListBlock(:final items, :final ordered) => _ListView(items: items, ordered: ordered),
      TableBlock(:final columns, :final rows) => _TableView(columns: columns, rows: rows),
      CodeBlock(:final language, :final code) => _CodeView(language: language, code: code),
      NoteBlock(:final style, :final text) => _NoteView(style: style, text: text),
      ImageBlock(:final src, :final caption) => _ImageView(src: src, caption: caption),
      UnknownBlock(:final type) => _skip(type),
    };
  }

  Widget _skip(String type) {
    debugPrint('Skipping unknown content block type: $type');
    return const SizedBox.shrink();
  }
}

/// Paragraph text with **bold** and `inline code` support.
class _Paragraph extends StatelessWidget {
  final String text;
  const _Paragraph({required this.text});

  static final _pattern = RegExp(r'(\*\*[^*]+\*\*|`[^`]+`)');

  @override
  Widget build(BuildContext context) {
    const base = TextStyle(fontSize: 16, height: 1.5, color: AppColors.ink);
    final spans = <TextSpan>[];
    var last = 0;
    for (final m in _pattern.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      final token = m.group(0)!;
      if (token.startsWith('**')) {
        spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ));
      } else {
        spans.add(TextSpan(
          text: token.substring(1, token.length - 1),
          style: const TextStyle(
            fontFamily: 'monospace',
            backgroundColor: Color(0xFFEEF2F6),
          ),
        ));
      }
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return Text.rich(TextSpan(style: base, children: spans));
  }
}

class _ListView extends StatelessWidget {
  final List<String> items;
  final bool ordered;
  const _ListView({required this.items, required this.ordered});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 26,
                  child: Text(
                    ordered ? '${i + 1}.' : '•',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    items[i],
                    style: const TextStyle(fontSize: 16, height: 1.45, color: AppColors.ink),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TableView extends StatelessWidget {
  final List<String> columns;
  final List<List<String>> rows;
  const _TableView({required this.columns, required this.rows});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: AppColors.border)),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: TableBorder.symmetric(
              inside: const BorderSide(color: AppColors.border),
            ),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AppColors.primaryTint),
                children: [for (final c in columns) _cell(c, bold: true)],
              ),
              for (final row in rows)
                TableRow(children: [for (final c in row) _cell(c)]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(String text, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 15,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            color: bold ? AppColors.primary : AppColors.ink,
          ),
        ),
      );
}

class _CodeView extends StatelessWidget {
  final String language;
  final String code;
  const _CodeView({required this.language, required this.code});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF1F2933),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  language,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
              IconButton(
                tooltip: 'Copy code',
                icon: const Icon(Icons.copy, color: Colors.white70, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Code copied')),
                  );
                },
              ),
            ],
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SelectableText(
              code,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 14,
                height: 1.5,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteView extends StatelessWidget {
  final String style;
  final String text;
  const _NoteView({required this.style, required this.text});

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String label) = switch (style) {
      'tip' => (Icons.tips_and_updates_outlined, const Color(0xFF15803D), 'Tip'),
      'warning' => (Icons.warning_amber_rounded, const Color(0xFFB45309), 'Warning'),
      _ => (Icons.info_outline, const Color(0xFF1D4ED8), 'Note'),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(text, style: const TextStyle(fontSize: 15, height: 1.45, color: AppColors.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageView extends StatelessWidget {
  final String src;
  final String? caption;
  const _ImageView({required this.src, this.caption});

  @override
  Widget build(BuildContext context) {
    final picture = src.toLowerCase().endsWith('.svg')
        ? SvgPicture.asset(src, fit: BoxFit.contain)
        : Image.asset(src, fit: BoxFit.contain);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            color: AppColors.primaryTint,
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            child: picture,
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: 6),
          Text(caption!, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
        ],
      ],
    );
  }
}
