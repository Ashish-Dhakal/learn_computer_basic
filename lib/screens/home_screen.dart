import 'package:flutter/material.dart';

import '../data/content_repository.dart';
import '../models/content.dart';
import '../onboarding.dart';
import 'chapter_screen.dart';
import 'quiz_screen.dart';

/// Home: a card for each chapter plus the final test.
class HomeScreen extends StatefulWidget {
  final PlanAnswers? plan;
  const HomeScreen({super.key, this.plan});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = ContentRepository();
  late final Future<CourseContent> _content = _repo.load();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Learn Computer Basics'),
        bottom: widget.plan == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(28),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '${widget.plan!.dailyMinutes} min a day',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ),
              ),
      ),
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
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (var i = 0; i < course.chapters.length; i++)
                _ChapterCard(
                  index: i + 1,
                  chapter: course.chapters[i],
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ChapterScreen(chapter: course.chapters[i]),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              _FinalTestCard(
                quiz: course.finalTest,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => QuizScreen(quiz: course.finalTest)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  final int index;
  final Chapter chapter;
  final VoidCallback onTap;
  const _ChapterCard({required this.index, required this.chapter, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(child: Text('$index')),
        title: Text(chapter.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('${chapter.summary}\n${chapter.sections.length} sections'),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _FinalTestCard extends StatelessWidget {
  final Quiz quiz;
  final VoidCallback onTap;
  const _FinalTestCard({required this.quiz, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF212121),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: const Icon(Icons.quiz_outlined, color: Colors.white, size: 32),
        title: Text(
          quiz.title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${quiz.questions.length} questions',
          style: const TextStyle(color: Colors.white70),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.white),
        onTap: onTap,
      ),
    );
  }
}
