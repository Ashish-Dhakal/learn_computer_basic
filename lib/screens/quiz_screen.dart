import 'package:flutter/material.dart';

import '../models/content.dart';

/// Final test: one question at a time, then a score summary.
class QuizScreen extends StatefulWidget {
  final Quiz quiz;
  const QuizScreen({super.key, required this.quiz});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _index = 0;
  int? _selected;
  int _score = 0;
  bool _finished = false;

  QuizQuestion get _current => widget.quiz.questions[_index];

  void _submitOrNext() {
    if (_selected == null) return;
    if (_selected == _current.answer) _score++;

    if (_index < widget.quiz.questions.length - 1) {
      setState(() {
        _index++;
        _selected = null;
      });
    } else {
      setState(() => _finished = true);
    }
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
          padding: const EdgeInsets.all(24),
          child: _finished ? _buildResult(context) : _buildQuestion(),
        ),
      ),
    );
  }

  Widget _buildQuestion() {
    final total = widget.quiz.questions.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LinearProgressIndicator(
          value: (_index + 1) / total,
          color: const Color(0xFF212121),
          backgroundColor: Colors.grey.shade200,
          minHeight: 4,
        ),
        const SizedBox(height: 12),
        Text('Question ${_index + 1} of $total', style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 12),
        Text(
          _current.question,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 24),
        Expanded(
          child: ListView.separated(
            itemCount: _current.options.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final selected = _selected == i;
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _selected = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFF212121) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected ? const Color(0xFF212121) : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _current.options[i],
                          style: TextStyle(
                            fontSize: 17,
                            color: selected ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                      Icon(
                        selected ? Icons.radio_button_checked : Icons.radio_button_off,
                        color: selected ? Colors.white : Colors.black45,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF212121)),
            onPressed: _selected == null ? null : _submitOrNext,
            child: Text(
              _index < total - 1 ? 'Next' : 'See result',
              style: const TextStyle(fontSize: 17),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResult(BuildContext context) {
    final total = widget.quiz.questions.length;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.emoji_events_outlined, size: 72, color: Color(0xFF212121)),
        const SizedBox(height: 24),
        const Text('Test complete', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Text('You scored $_score out of $total', style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 40),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF212121)),
            onPressed: _restart,
            child: const Text('Try again', style: TextStyle(fontSize: 17)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Back to home', style: TextStyle(fontSize: 17)),
          ),
        ),
      ],
    );
  }
}
