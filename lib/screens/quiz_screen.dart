import 'package:flutter/material.dart';

import '../ads/ads_manager.dart';
import '../models/content.dart';
import '../theme.dart';

/// Quiz: one question at a time with instant feedback, then a score summary.
/// In chapter mode it pops with `true` when the user passes (at least two-thirds correct).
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
  bool get _answered => _selected != null;
  bool get _passed => _total > 0 && _score * 3 >= _total * 2;

  // Hint: a rewarded ad removes one wrong option for the current question.
  int? _hiddenOption;

  void _choose(int i) {
    if (_answered) return;
    setState(() {
      _selected = i;
      if (i == _current.answer) _score++;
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
    final percent = _total == 0 ? 0.0 : _score / _total;
    final headline = _passed
        ? (widget.isChapterQuiz ? 'Chapter complete!' : 'Great job!')
        : 'Keep practising';
    final message = _passed
        ? 'You got $_score of $_total right.'
        : 'You got $_score of $_total right. Review the chapter and try again.';

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 170,
          height: 170,
          child: Stack(
            alignment: Alignment.center,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: percent),
                duration: const Duration(milliseconds: 800),
                builder: (_, value, _) => CircularProgressIndicator(
                  value: value,
                  strokeWidth: 14,
                  strokeCap: StrokeCap.round,
                  color: _passed ? AppColors.success : AppColors.danger,
                  backgroundColor: AppColors.border,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$_score/$_total',
                    style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
                  ),
                  Text(
                    '${(percent * 100).round()}%',
                    style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Text(
          headline,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, color: AppColors.muted, height: 1.4),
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
