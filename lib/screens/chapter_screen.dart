import 'package:flutter/material.dart';

import '../models/content.dart';

/// Shows every section of one chapter.
class ChapterScreen extends StatelessWidget {
  final Chapter chapter;
  const ChapterScreen({super.key, required this.chapter});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(chapter.title)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(chapter.summary, style: const TextStyle(fontSize: 16, color: Colors.black54)),
          const SizedBox(height: 24),
          for (final section in chapter.sections) ...[
            Text(
              section.heading,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(section.body, style: const TextStyle(fontSize: 17, height: 1.5)),
            const SizedBox(height: 24),
          ],
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to chapters', style: TextStyle(fontSize: 17)),
            ),
          ),
        ],
      ),
    );
  }
}
