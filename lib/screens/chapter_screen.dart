import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/content.dart';
import '../theme.dart';
import '../widgets/content_blocks.dart';
import 'quiz_screen.dart';

/// One chapter: illustration, summary, sections (rendered from blocks), then the chapter quiz.
/// Pops with `true` when the user passes the chapter quiz.
class ChapterScreen extends StatelessWidget {
  final Chapter chapter;
  final bool isDone;
  const ChapterScreen({super.key, required this.chapter, this.isDone = false});

  Future<void> _takeQuiz(BuildContext context) async {
    final passed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => QuizScreen(quiz: chapter.quiz, isChapterQuiz: true),
      ),
    );
    if (passed == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(chapter.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SvgPicture.asset(
              chapter.image,
              height: 190,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            chapter.summary,
            style: const TextStyle(fontSize: 16, height: 1.45, color: AppColors.ink),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < chapter.sections.length; i++) ...[
            _SectionCard(number: i + 1, section: chapter.sections[i]),
            const SizedBox(height: 14),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: FilledButton.icon(
          onPressed: () => _takeQuiz(context),
          icon: Icon(isDone ? Icons.replay : Icons.quiz_outlined),
          label: Text(isDone ? 'Retake chapter quiz' : 'Take chapter quiz'),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final int number;
  final Section section;
  const _SectionCard({required this.number, required this.section});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primaryTint,
                child: Text(
                  '$number',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  section.heading,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ContentBlocks(blocks: section.blocks),
        ],
      ),
    );
  }
}
