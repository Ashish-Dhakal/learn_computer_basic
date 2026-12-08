import 'dart:async';

import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../data/progress_store.dart';
import '../models/content.dart';
import '../theme.dart';
import '../widgets/remote_image.dart';
import 'about_us_screen.dart';
import 'certificate_screen.dart';
import 'chapter_screen.dart';
import 'quiz_screen.dart';

/// Home: a "continue" hero, the chapter grid and the final test.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = ContentRepository();
  late final Future<CourseContent> _content = _repo.load();
  final Set<String> _done = {};
  bool _finalPassed = false;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  /// Progress is stored only on this device.
  Future<void> _loadProgress() async {
    final done = await ProgressStore.completedChapters();
    final finalPassed = await ProgressStore.finalTestPassed();
    if (!mounted) return;
    setState(() {
      _done
        ..clear()
        ..addAll(done);
      _finalPassed = finalPassed;
    });
  }

  /// A chapter is open when it is the first one or the previous one is done.
  bool _isLocked(List<Chapter> chapters, int i) {
    if (i == 0) return false;
    return !_done.contains(chapters[i - 1].id);
  }

  Future<void> _openChapter(CourseContent course, int i) async {
    final chapter = course.chapters[i];
    if (!mounted) return;
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ChapterScreen(chapter: chapter, isDone: _done.contains(chapter.id)),
      ),
    );
    if (completed == true) {
      await ProgressStore.markChapterCompleted(chapter.id);
      if (mounted) setState(() => _done.add(chapter.id));
    }
  }

  Future<void> _openFinalTest(CourseContent course) async {
    final allDone = course.chapters.every((c) => _done.contains(c.id));
    if (!allDone) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Finish every chapter to unlock the final test.')),
      );
      return;
    }
    final passed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => QuizScreen(quiz: course.finalTest, isFinalTest: true),
      ),
    );
    if (passed == true) {
      await ProgressStore.markFinalTestPassed();
      if (mounted) setState(() => _finalPassed = true);
    }
  }

  void _openCertificate(CourseContent course) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CertificateScreen(
          chapters: course.chapters,
          finalTestTitle: course.finalTest.title,
        ),
      ),
    );
  }

  /// First chapter that is not finished yet, or null when all are done.
  int? _nextIndex(List<Chapter> chapters) {
    for (var i = 0; i < chapters.length; i++) {
      if (!_done.contains(chapters[i].id)) return i;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<CourseContent>(
          future: _content,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text('Could not load content: ${snapshot.error}'));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final course = snapshot.requireData;
            final chapters = course.chapters;
            final total = chapters.length;
            final percent = total == 0 ? 0.0 : _done.length / total;
            final allDone = total > 0 && _done.length == total;
            final nextIndex = _nextIndex(chapters);

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                _Header(
                  onAboutUs: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AboutUsScreen()),
                  ),
                ),
                const SizedBox(height: 20),
                _ContinueCard(
                  chapter: nextIndex == null ? null : chapters[nextIndex],
                  number: nextIndex == null ? null : nextIndex + 1,
                  percent: percent,
                  done: _done.length,
                  total: total,
                  onTap: () {
                    if (allDone) {
                      _openFinalTest(course);
                    } else if (nextIndex != null) {
                      _openChapter(course, nextIndex);
                    }
                  },
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Chapters',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${_done.length}/$total done',
                      style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.74,
                  children: [
                    for (var i = 0; i < total; i++)
                      _ChapterTile(
                        chapter: chapters[i],
                        index: i + 1,
                        locked: _isLocked(chapters, i),
                        done: _done.contains(chapters[i].id),
                        onTap: () => _isLocked(chapters, i)
                            ? ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Finish the previous chapter first.')),
                              )
                            : _openChapter(course, i),
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                _FinalTestCard(
                  quiz: course.finalTest,
                  locked: !allDone,
                  onTap: () => _openFinalTest(course),
                ),
                const SizedBox(height: 16),
                _CertificateCard(
                  unlocked: allDone && _finalPassed,
                  onTap: () => _openCertificate(course),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onAboutUs;
  const _Header({required this.onAboutUs});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back',
                style: TextStyle(color: AppColors.muted, fontSize: 15, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 2),
              Text(
                'Learn Computer Basics',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'About us',
          onPressed: onAboutUs,
          icon: const Icon(Icons.info_outline_rounded, color: AppColors.ink),
        ),
      ],
    );
  }
}

class _ContinueCard extends StatelessWidget {
  final Chapter? chapter;
  final int? number;
  final double percent;
  final int done;
  final int total;
  final VoidCallback onTap;

  const _ContinueCard({
    required this.chapter,
    required this.number,
    required this.percent,
    required this.done,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final allDone = chapter == null;
    final title = allDone ? 'All chapters complete' : chapter!.shortTitle;
    final subtitle = allDone
        ? 'Take the final test to finish the course'
        : 'Chapter $number · ${chapter!.sections.length} sections · quiz';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  allDone ? 'COURSE DONE' : 'UP NEXT',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 16),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            allDone ? Icons.emoji_events_outlined : Icons.play_arrow_rounded,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            allDone ? 'Final test' : 'Continue',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // White disc so the blue ring and numbers stand out on the blue card.
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Fill the whole disc. The default indicator is only 36px and sits inside the text.
                SizedBox.square(
                  dimension: 88,
                  child: CircularProgressIndicator(
                    value: percent,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    color: AppColors.primary,
                    backgroundColor: AppColors.primaryTint,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(percent * 100).round()}%',
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$done/$total',
                      style: const TextStyle(color: AppColors.muted, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  final Chapter chapter;
  final int index;
  final bool locked;
  final bool done;
  final VoidCallback onTap;

  const _ChapterTile({
    required this.chapter,
    required this.index,
    required this.locked,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: done ? AppColors.success : AppColors.border,
              width: done ? 1.5 : 1,
            ),
            boxShadow: AppColors.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 5,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                        child: Opacity(
                          opacity: locked ? 0.4 : 1,
                          child: Container(
                            color: AppColors.primaryTint,
                            padding: const EdgeInsets.all(10),
                            child: RemoteImage(src: chapter.image, fit: BoxFit.contain),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: _StatusBadge(done: done, locked: locked),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CHAPTER $index',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                          color: locked ? AppColors.locked : AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        chapter.shortTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.2,
                          fontWeight: FontWeight.w800,
                          color: locked ? AppColors.locked : AppColors.ink,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${chapter.sections.length} sections',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool done;
  final bool locked;
  const _StatusBadge({required this.done, required this.locked});

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color) = done
        ? (Icons.check, AppColors.success)
        : locked
            ? (Icons.lock_outline, AppColors.locked)
            : (Icons.play_arrow_rounded, AppColors.primary);
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: AppColors.softShadow,
      ),
      child: Icon(icon, size: 18, color: color),
    );
  }
}

class _CertificateCard extends StatelessWidget {
  final bool unlocked;
  final VoidCallback onTap;
  const _CertificateCard({required this.unlocked, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            color: unlocked ? AppColors.primaryTint : const Color(0xFFE5E7EB),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: unlocked ? AppColors.primary : Colors.transparent),
          ),
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  unlocked ? Icons.workspace_premium_outlined : Icons.lock_outline,
                  color: unlocked ? AppColors.primary : AppColors.locked,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Certificate',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      unlocked
                          ? 'Create your certificate. It can be made once.'
                          : 'Pass every chapter quiz and the final test to unlock',
                      style: const TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: unlocked ? AppColors.primary : AppColors.locked,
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
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: locked ? null : AppColors.darkGradient,
            color: locked ? const Color(0xFFE5E7EB) : null,
            borderRadius: BorderRadius.circular(24),
          ),
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: locked ? Colors.white : Colors.white12,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  locked ? Icons.lock_outline : Icons.emoji_events_outlined,
                  color: locked ? AppColors.locked : AppColors.amber,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quiz.title,
                      style: TextStyle(
                        color: locked ? AppColors.muted : Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      locked
                          ? 'Complete all chapters to unlock'
                          : '${quiz.questions.length} questions · cover everything',
                      style: TextStyle(
                        color: locked ? AppColors.muted : Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: locked ? AppColors.locked : Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
