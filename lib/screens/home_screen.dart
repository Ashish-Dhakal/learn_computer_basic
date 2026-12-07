import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/content_repository.dart';
import '../models/content.dart';
import '../onboarding.dart';
import '../theme.dart';
import 'chapter_screen.dart';
import 'quiz_screen.dart';

const List<IconData> kChapterIcons = [
  Icons.lightbulb_outline,
  Icons.memory,
  Icons.apps_outlined,
  Icons.folder_outlined,
  Icons.keyboard_alt_outlined,
  Icons.public,
];

/// Home: progress, a grid of chapter cards and the final test.
class HomeScreen extends StatefulWidget {
  final PlanAnswers? plan;
  const HomeScreen({super.key, this.plan});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = ContentRepository();
  late final Future<CourseContent> _content = _repo.load();
  final Set<String> _done = {};

  /// A chapter is open when it is the first one or the previous one is done.
  bool _isLocked(List<Chapter> chapters, int i) {
    if (i == 0) return false;
    return !_done.contains(chapters[i - 1].id);
  }

  Future<void> _openChapter(CourseContent course, int i) async {
    final chapter = course.chapters[i];
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ChapterScreen(chapter: chapter, isDone: _done.contains(chapter.id)),
      ),
    );
    if (completed == true) {
      setState(() => _done.add(chapter.id));
    }
  }

  void _openFinalTest(CourseContent course) {
    final allDone = course.chapters.every((c) => _done.contains(c.id));
    if (!allDone) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Finish every chapter to unlock the final test.')),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => QuizScreen(quiz: course.finalTest)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learn Computer Basics')),
      body: FutureBuilder<CourseContent>(
        future: _content,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Could not load content: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final course = snapshot.requireData;
          final total = course.chapters.length;
          final percent = total == 0 ? 0.0 : _done.length / total;
          final allDone = _done.length == total && total > 0;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (widget.plan != null)
                Text(
                  'Daily goal: ${widget.plan!.dailyMinutes} minutes',
                  style: const TextStyle(color: AppColors.muted, fontSize: 15),
                ),
              const SizedBox(height: 16),
              _ProgressCard(percent: percent, done: _done.length, total: total),
              const SizedBox(height: 24),
              const Text(
                'Chapters',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.82,
                children: [
                  for (var i = 0; i < total; i++)
                    _ChapterTile(
                      chapter: course.chapters[i],
                      icon: kChapterIcons[i % kChapterIcons.length],
                      index: i + 1,
                      locked: _isLocked(course.chapters, i),
                      done: _done.contains(course.chapters[i].id),
                      onTap: () => _isLocked(course.chapters, i)
                          ? ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Finish the previous chapter first.')),
                            )
                          : _openChapter(course, i),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              _FinalTestCard(
                quiz: course.finalTest,
                locked: !allDone,
                onTap: () => _openFinalTest(course),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final double percent;
  final int done;
  final int total;
  const _ProgressCard({required this.percent, required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Your progress', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              Text(
                '${(percent * 100).round()}%',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: percent,
              minHeight: 10,
              backgroundColor: AppColors.primaryTint,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$done of $total chapters completed',
            style: const TextStyle(color: AppColors.muted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  final Chapter chapter;
  final IconData icon;
  final int index;
  final bool locked;
  final bool done;
  final VoidCallback onTap;

  const _ChapterTile({
    required this.chapter,
    required this.icon,
    required this.index,
    required this.locked,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: done ? AppColors.primary : AppColors.border, width: done ? 1.5 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Opacity(
                      opacity: locked ? 0.4 : 1,
                      child: SvgPicture.asset(
                        chapter.image,
                        width: 72,
                        height: 48,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Icon(
                    done ? Icons.check_circle : (locked ? Icons.lock_outline : Icons.play_circle_outline),
                    color: done ? AppColors.primary : (locked ? AppColors.locked : AppColors.muted),
                    size: 22,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                'Chapter $index',
                style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                chapter.title.replaceFirst(RegExp(r'^Chapter \d+:\s*'), ''),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: locked ? AppColors.locked : AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${chapter.sections.length} ${chapter.sections.length == 1 ? 'section' : 'sections'}',
                style: const TextStyle(fontSize: 13, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinalTestCard extends StatelessWidget {
  final Quiz quiz;
  final bool locked;
  final VoidCallback onTap;
  const _FinalTestCard({required this.quiz, required this.locked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: locked ? const Color(0xFF374151) : AppColors.primary,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(locked ? Icons.lock_outline : Icons.emoji_events_outlined, color: Colors.white, size: 36),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quiz.title,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      locked
                          ? 'Complete all chapters to unlock'
                          : '${quiz.questions.length} questions',
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
