import 'package:flutter/material.dart';

import '../ads/ads_manager.dart';
import '../models/content.dart';
import '../theme.dart';

/// Quiz: one question at a time with instant feedback, then a score summary.
/// In chapter mode it pops with `true` when the user passes (at least two-thirds correct).
class QuizScreen extends StatefulWidget {
  final Quiz quiz;
  final bool isChapterQuiz;
  final bool isFinalTest;
  const QuizScreen({
    super.key,
    required this.quiz,
    this.isChapterQuiz = false,
    this.isFinalTest = false,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  static const _letters = ['A', 'B', 'C', 'D', 'E', 'F'];

  int _index = 0;
  int? _selected;
  int _score = 0;
  bool _finished = false;
  // Whether each answered question was right, in order. Used for the result review.
  final List<bool> _correctByQuestion = [];

  QuizQuestion get _current => widget.quiz.questions[_index];
  int get _total => widget.quiz.questions.length;
  bool get _answered => _selected != null;
  bool get _passed => _total > 0 && _score * 3 >= _total * 2;
  // Chapter and final quizzes return a result to the caller; the practice mode does not.
  bool get _returnsResult => widget.isChapterQuiz || widget.isFinalTest;

  // Hint: a rewarded ad removes one wrong option for the current question.
  int? _hiddenOption;

  void _choose(int i) {
    if (_answered) return;
    setState(() {
      _selected = i;
      final correct = i == _current.answer;
      if (correct) _score++;
      _correctByQuestion.add(correct);
    });
  }

  void _next() {
    if (!_answered) return;
    setState(() {
      if (_index < _total - 1) {
        _index++;
        _selected = null;
        _hiddenOption = null;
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
      _hiddenOption = null;
      _correctByQuestion.clear();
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
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: (_index + 1) / _total),
                  duration: const Duration(milliseconds: 300),
                  builder: (_, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 10,
                    color: AppColors.primary,
                    backgroundColor: AppColors.primaryTint,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_index + 1}/$_total',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppColors.heroGradient,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppColors.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'QUESTION ${_index + 1}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _current.question,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Expanded(
          child: ListView.separated(
            itemCount: _current.options.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) => _OptionTile(
              letter: _letters[i % _letters.length],
              text: _current.options[i],
              state: _stateFor(i),
              onTap: () => _choose(i),
            ),
          ),
        ),
        if (widget.isChapterQuiz && !_answered && _hiddenOption == null) ...[
          OutlinedButton.icon(
            onPressed: _watchForHint,
            icon: const Icon(Icons.smart_display_outlined),
            label: const Text('Watch an ad for a hint'),
          ),
          const SizedBox(height: 8),
        ],
        _feedbackLine(),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _answered ? _next : null,
          child: Text(_index < _total - 1 ? 'Next question' : 'See result'),
        ),
      ],
    );
  }

  void _watchForHint() {
    // 4. Rewarded ad: the hint is given only after the user watches it to the end.
    AdsManager.showRewarded(
      onRewarded: _revealHint,
      onUnavailable: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('The hint is not ready yet. Please try again.')),
        );
      },
    );
  }

  void _revealHint() {
    if (!mounted || _answered) return;
    final wrong = [
      for (var i = 0; i < _current.options.length; i++)
        if (i != _current.answer) i,
    ];
    if (wrong.isEmpty) return;
    setState(() => _hiddenOption = wrong.first);
  }

  _OptionState _stateFor(int i) {
    if (!_answered && i == _hiddenOption) return _OptionState.hidden;
    if (!_answered) return _OptionState.idle;
    if (i == _current.answer) return _OptionState.correct;
    if (i == _selected) return _OptionState.wrong;
    return _OptionState.dimmed;
  }

  Widget _feedbackLine() {
    if (!_answered) {
      return const Text(
        'Pick an answer to continue',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, fontWeight: FontWeight.w600),
      );
    }
    final correct = _selected == _current.answer;
    return Text(
      correct ? 'Correct!' : 'Not quite. The green answer is right.',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: correct ? AppColors.success : AppColors.danger,
        fontWeight: FontWeight.w800,
        fontSize: 16,
      ),
    );
  }

  Widget _buildResult() {
    final percent = _total == 0 ? 0 : (_score * 100 / _total).round();
    final wrong = _total - _score;
    final passMark = (_total * 2 / 3).ceil();
    final headline = _passed
        ? (widget.isChapterQuiz ? 'Chapter complete!' : 'Great job!')
        : 'Keep practising';
    final message = _passed
        ? 'You passed with $_score of $_total correct.'
        : 'You need $passMark correct to pass. Review the chapter and try again.';

    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        _ResultHero(
          passed: _passed,
          headline: headline,
          message: message,
          percent: percent,
          score: _score,
          total: _total,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: 'Correct',
                value: '$_score',
                icon: Icons.check_rounded,
                color: AppColors.success,
                tint: AppColors.successTint,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                label: 'Wrong',
                value: '$wrong',
                icon: Icons.close_rounded,
                color: AppColors.danger,
                tint: AppColors.dangerTint,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                label: 'Pass mark',
                value: '$passMark/$_total',
                icon: Icons.flag_outlined,
                color: AppColors.primary,
                tint: AppColors.primaryTint,
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        const Text(
          'Your answers',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < _correctByQuestion.length; i++)
              _AnswerDot(number: i + 1, correct: _correctByQuestion[i]),
          ],
        ),
        const SizedBox(height: 32),
        if (_returnsResult && _passed)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continue'),
          )
        else
          FilledButton(onPressed: _restart, child: const Text('Try again')),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(_returnsResult ? false : null),
          child: Text(widget.isChapterQuiz ? 'Back to chapter' : 'Back to home'),
        ),
      ],
    );
  }
}

class _ResultHero extends StatelessWidget {
  final bool passed;
  final String headline;
  final String message;
  final int percent;
  final int score;
  final int total;

  const _ResultHero({
    required this.passed,
    required this.headline,
    required this.message,
    required this.percent,
    required this.score,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: passed ? AppColors.heroGradient : AppColors.darkGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: Icon(
                  passed ? Icons.emoji_events_rounded : Icons.refresh_rounded,
                  color: passed ? AppColors.primary : AppColors.dark,
                  size: 28,
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$percent%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$score of $total',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            headline,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color tint;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _AnswerDot extends StatelessWidget {
  final int number;
  final bool correct;

  const _AnswerDot({required this.number, required this.correct});

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppColors.success : AppColors.danger;
    final tint = correct ? AppColors.successTint : AppColors.dangerTint;
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint,
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.5),
      ),
      child: Text(
        '$number',
        style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 15),
      ),
    );
  }
}

enum _OptionState { idle, correct, wrong, dimmed, hidden }

class _OptionTile extends StatelessWidget {
  final String letter;
  final String text;
  final _OptionState state;
  final VoidCallback onTap;

  const _OptionTile({
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (Color border, Color fill, Color badge, IconData? trailing, Color trailingColor) =
        switch (state) {
      _OptionState.correct => (
          AppColors.success,
          AppColors.successTint,
          AppColors.success,
          Icons.check_circle,
          AppColors.success,
        ),
      _OptionState.wrong => (
          AppColors.danger,
          AppColors.dangerTint,
          AppColors.danger,
          Icons.cancel,
          AppColors.danger,
        ),
      _OptionState.hidden => (
          AppColors.border,
          const Color(0xFFF9FAFB),
          const Color(0xFFF3F4F6),
          Icons.do_not_disturb_alt_outlined,
          AppColors.locked,
        ),
      _OptionState.dimmed => (
          AppColors.border,
          Colors.white,
          const Color(0xFFF3F4F6),
          null,
          AppColors.muted,
        ),
      _OptionState.idle => (
          AppColors.border,
          Colors.white,
          const Color(0xFFF3F4F6),
          null,
          AppColors.muted,
        ),
    };

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: state == _OptionState.idle ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: state == _OptionState.idle ? 1 : 1.8),
          ),
          child: Opacity(
            opacity: state == _OptionState.dimmed ? 0.55 : 1,
            child: Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: badge,
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: (state == _OptionState.correct || state == _OptionState.wrong)
                          ? Colors.white
                          : AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                if (trailing != null) Icon(trailing, color: trailingColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
