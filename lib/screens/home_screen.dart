import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../ads/ads_manager.dart';
import '../data/content_repository.dart';
import '../models/content.dart';
import '../services/reminder_service.dart';
import '../theme.dart';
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
  TimeOfDay? _reminder;

  @override
  void initState() {
    super.initState();
    ReminderService.savedTime().then((t) {
      if (mounted) setState(() => _reminder = t);
    });
  }

  Future<void> _editReminder() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminder ?? const TimeOfDay(hour: 19, minute: 0),
    );
    if (picked == null) return;
    await ReminderService.requestPermission();
    await ReminderService.setDailyReminder(picked);
    if (mounted) setState(() => _reminder = picked);
  }

  /// A chapter is open when it is the first one or the previous one is done.
  bool _isLocked(List<Chapter> chapters, int i) {
    if (i == 0) return false;
    return !_done.contains(chapters[i - 1].id);
  }

  Future<void> _openChapter(CourseContent course, int i) async {
    final chapter = course.chapters[i];
    // Interstitial before a chapter opens. Each chapter shows it at most once every 5 minutes.
    final adClosed = Completer<void>();
    AdsManager.showChapterInterstitial(chapter.id, onClosed: () => adClosed.complete());
    await adClosed.future;
    if (!mounted) return;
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
                _Header(reminderText: _reminder?.format(context), onEdit: _editReminder),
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
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String? reminderText; // already formatted, e.g. "7:00 PM"
  final VoidCallback onEdit;
  const _Header({required this.reminderText, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Welcome back',
          style: TextStyle(color: AppColors.muted, fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        const Text(
          'Learn Computer Basics',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, height: 1.15),
        ),
        const SizedBox(height: 10),
        InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onEdit,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
            decoration: BoxDecoration(
              color: AppColors.primaryTint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.notifications_none_rounded, size: 18, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  reminderText == null
                      ? 'Set a daily reminder'
                      : 'Daily reminder $reminderText',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.edit_outlined, size: 15, color: AppColors.primary),
              ],
            ),
          ),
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
          SizedBox(
            width: 88,
            height: 88,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: percent,
                  strokeWidth: 8,
                  strokeCap: StrokeCap.round,
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${(percent * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$done/$total',
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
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
                            child: SvgPicture.asset(chapter.image, fit: BoxFit.contain),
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
