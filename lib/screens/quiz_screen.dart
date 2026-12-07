import 'package:flutter/material.dart';

import '../models/content.dart';
import '../theme.dart';

/// Quiz: one question at a time, then a score summary.
/// In chapter mode it pops with `true` when the user passes (2 of 3 or better
/// for a 3-question quiz; at least two-thirds of the questions in general).
class QuizScreen extends StatefulWidget {
  final Quiz quiz;
  final bool isChapterQuiz;
  const QuizScreen({super.key, required this.quiz, this.isChapterQuiz = false});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  static const _letters = ['A', 'B', 'C', 'D', 'E', 'F'];

  int _index = 0;
  int? _selected;
  int _score = 0;
  bool _finished = false;

  QuizQuestion get _current => widget.quiz.questions[_index];
  int get _total => widget.quiz.questions.length;
  bool get _passed => _total > 0 && _score * 3 >= _total * 2;

  void _submitOrNext() {
    if (_selected == null) return;
    if (_selected == _current.answer) _score++;

    setState(() {
      if (_index < _total - 1) {
        _index++;
        _selected = null;
      } else {
        _finished = true;
      }
    });
  }

  void _restart() {
    setState(() {
      _index = 0;
      _selected = null;
      _score = 0;
      _finished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.quiz.title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: _finished ? _buildResult() : _buildQuestion(),
        ),
      ),
    );
  }

  Widget _buildQuestion() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Question ${_index + 1} of $_total',
              style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
            ),
            Text(
              'Score $_score',
              style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: (_index + 1) / _total,
            minHeight: 8,
            color: AppColors.primary,
            backgroundColor: AppColors.primaryTint,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          _current.question,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.3),
        ),
        const SizedBox(height: 20),
        Expanded(
          child: ListView.separated(
            itemCount: _current.options.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _OptionTile(
              letter: _letters[i % _letters.length],
              text: _current.options[i],
              selected: _selected == i,
              onTap: () => setState(() => _selected = i),
            ),
          ),
        ),
        FilledButton(
          onPressed: _selected == null ? null : _submitOrNext,
          child: Text(_index < _total - 1 ? 'Next' : 'See result'),
        ),
      ],
    );
  }

  Widget _buildResult() {
    final percent = _total == 0 ? 0.0 : _score / _total;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 150,
          height: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: percent,
                strokeWidth: 12,
                strokeCap: StrokeCap.round,
                color: AppColors.primary,
                backgroundColor: AppColors.primaryTint,
              ),
              Text(
                '$_score/$_total',
                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'Test complete',
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          _passed
              ? (widget.isChapterQuiz ? 'Chapter complete. Well done!' : 'Nice work. Keep it up!')
              : 'Review the chapter and try again.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: AppColors.muted),
        ),
        const Spacer(),
        if (widget.isChapterQuiz && _passed)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continue'),
          )
        else
          FilledButton(onPressed: _restart, child: const Text('Try again')),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(widget.isChapterQuiz ? false : null),
          child: Text(widget.isChapterQuiz ? 'Back to chapter' : 'Back to home'),
        ),
      ],
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String letter;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _OptionTile({
    required this.letter,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryTint : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: selected ? AppColors.primary : const Color(0xFFF3F4F6),
                child: Text(
                  letter,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.muted,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
