import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../ads/ads_manager.dart';
import '../models/content.dart';
import '../theme.dart';
import '../widgets/content_blocks.dart';
import 'quiz_screen.dart';

/// One chapter: hero illustration, summary, sections, then the chapter quiz.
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
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 260,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.fromLTRB(56, 0, 16, 14),
              title: Text(
                chapter.shortTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: AppColors.primaryTint),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 70, 24, 40),
                    child: SvgPicture.asset(chapter.image, fit: BoxFit.contain),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x99000000)],
                        stops: [0.55, 1],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _SummaryPanel(text: chapter.summary, sections: chapter.sections.length),
                const SizedBox(height: 20),
                for (var i = 0; i < chapter.sections.length; i++) ...[
                  _SectionCard(number: i + 1, section: chapter.sections[i]),
                  const SizedBox(height: 16),
                  // 3. Native ad after every 4th section.
                  if ((i + 1) % AdsManager.nativeAdEvery == 0) ...[
                    const NativeAdView(),
                    const SizedBox(height: 16),
                  ],
                ],
              ]),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: FilledButton.icon(
            onPressed: () => _takeQuiz(context),
            icon: Icon(isDone ? Icons.replay : Icons.quiz_outlined),
            label: Text(isDone ? 'Retake chapter quiz' : 'Take chapter quiz'),
          ),
        ),
      ),
    );
  }
}

class _SummaryPanel extends StatelessWidget {
  final String text;
  final int sections;
  const _SummaryPanel({required this.text, required this.sections});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primaryTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.ink),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.menu_book_outlined, size: 18, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                '$sections sections · 1 quiz',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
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
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  gradient: AppColors.heroGradient,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$number',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  section.heading,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ContentBlocks(blocks: section.blocks),
        ],
      ),
    );
  }
}
