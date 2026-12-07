import 'package:flutter/material.dart';

/// Answers collected during onboarding, used to build the learning plan.
class PlanAnswers {
  final Set<String> goals;
  final String experience;
  final int dailyMinutes;

  const PlanAnswers({
    required this.goals,
    required this.experience,
    required this.dailyMinutes,
  });
}

const List<String> kGoalOptions = [
  'Basic computer use',
  'Files and folders',
  'Keyboard and mouse',
  'Typing',
  'Internet and email',
];

const List<String> kExperienceOptions = [
  "I've never used a computer",
  'I use a phone but not a computer',
  'I use a computer sometimes',
];

const List<int> kMinuteOptions = [5, 10, 15, 20];

/// Multi-step onboarding: intro -> goals -> experience -> time -> building -> plan.
/// Calls [onFinished] with the answers when the user taps "Start learning".
class OnboardingFlow extends StatefulWidget {
  final ValueChanged<PlanAnswers> onFinished;
  const OnboardingFlow({super.key, required this.onFinished});

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  static const int _stepCount = 6; // intro, goals, experience, time, building, plan
  final PageController _pages = PageController();
  int _step = 0;

  final Set<String> _goals = {};
  String? _experience;
  int? _minutes;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int step) {
    setState(() => _step = step);
    _pages.animateToPage(
      step,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).maybePop();
    } else {
      _goTo(_step - 1);
    }
  }

  bool get _canContinue {
    switch (_step) {
      case 1:
        return _goals.isNotEmpty;
      case 2:
        return _experience != null;
      case 3:
        return _minutes != null;
      default:
        return true;
    }
  }

  void _next() {
    if (_step == 4) return; // building step advances on its own
    if (_step == 5) {
      widget.onFinished(PlanAnswers(
        goals: Set.of(_goals),
        experience: _experience!,
        dailyMinutes: _minutes!,
      ));
      return;
    }
    _goTo(_step + 1);
  }

  void _onBuilt() {
    if (mounted && _step == 4) _goTo(5);
  }

  @override
  Widget build(BuildContext context) {
    final showNav = _step != 4;
    final buttonLabel = _step == 0
        ? 'Create My Plan'
        : _step == 5
            ? 'Start learning'
            : 'Continue';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _step == 4 ? null : _back,
        ),
        title: LinearProgressIndicator(
          value: (_step + 1) / _stepCount,
          backgroundColor: Colors.grey.shade200,
          color: const Color(0xFF212121),
          minHeight: 4,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      body: SafeArea(
        child: PageView(
          controller: _pages,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _IntroPage(),
            _ChoicePage<String>(
              title: 'What do you want to learn?',
              subtitle: 'Pick one or more topics.',
              multi: true,
              options: kGoalOptions,
              labelOf: (o) => o,
              isSelected: (o) => _goals.contains(o),
              onTap: (o) => setState(() {
                _goals.contains(o) ? _goals.remove(o) : _goals.add(o);
              }),
            ),
            _ChoicePage<String>(
              title: 'How comfortable are you with computers?',
              options: kExperienceOptions,
              labelOf: (o) => o,
              isSelected: (o) => _experience == o,
              onTap: (o) => setState(() => _experience = o),
            ),
            _ChoicePage<int>(
              title: 'How much time can you spend each day?',
              options: kMinuteOptions,
              labelOf: (o) => '$o minutes',
              isSelected: (o) => _minutes == o,
              onTap: (o) => setState(() => _minutes = o),
            ),
            _BuildingPage(onDone: _onBuilt),
            _PlanPage(
              goals: _goals,
              minutes: _minutes ?? 10,
              experience: _experience ?? kExperienceOptions.first,
            ),
          ],
        ),
      ),
      bottomNavigationBar: showNav
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: SizedBox(
                height: 56,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF212121),
                    disabledBackgroundColor: Colors.grey.shade300,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _canContinue ? _next : null,
                  child: Text(buttonLabel, style: const TextStyle(fontSize: 18)),
                ),
              ),
            )
          : null,
    );
  }
}

// ---------------------------------------------------------------------------
// Pages
// ---------------------------------------------------------------------------

class _IntroPage extends StatelessWidget {
  static const _points = [
    (Icons.person_outline, 'Learn at your pace', 'Short lessons you can finish in a few minutes.'),
    (Icons.flag_outlined, 'A clear path', 'Know exactly what to learn and in what order.'),
    (Icons.rocket_launch_outlined, 'Build real skills', 'Start with the basics and move on with confidence.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          CircleAvatar(
            radius: 72,
            backgroundColor: Colors.grey.shade200,
            child: const Icon(Icons.auto_awesome, size: 64, color: Color(0xFF212121)),
          ),
          const SizedBox(height: 32),
          const Text(
            "Before we start, let's create your plan.",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.2),
          ),
          const SizedBox(height: 28),
          for (final p in _points) _PointTile(icon: p.$1, title: p.$2, subtitle: p.$3),
          const Spacer(),
          const Text(
            'Takes less than 60 seconds',
            style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _PointTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _PointTile({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF212121)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontSize: 15, color: Colors.black54)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoicePage<T> extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool multi;
  final List<T> options;
  final String Function(T) labelOf;
  final bool Function(T) isSelected;
  final void Function(T) onTap;

  const _ChoicePage({
    required this.title,
    this.subtitle,
    this.multi = false,
    required this.options,
    required this.labelOf,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, height: 1.2)),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(subtitle!, style: const TextStyle(fontSize: 16, color: Colors.black54)),
          ],
          const SizedBox(height: 24),
          Expanded(
            child: ListView.separated(
              itemCount: options.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, i) {
                final option = options[i];
                final selected = isSelected(option);
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onTap(option),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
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
                            labelOf(option),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w500,
                              color: selected ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                        Icon(
                          multi
                              ? (selected ? Icons.check_box : Icons.check_box_outline_blank)
                              : (selected ? Icons.radio_button_checked : Icons.radio_button_off),
                          color: selected ? Colors.white : Colors.black45,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Short "building your plan" pause, then advances the flow.
class _BuildingPage extends StatefulWidget {
  final VoidCallback onDone;
  const _BuildingPage({required this.onDone});

  @override
  State<_BuildingPage> createState() => _BuildingPageState();
}

class _BuildingPageState extends State<_BuildingPage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), widget.onDone);
  }

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Color(0xFF212121)),
          SizedBox(height: 24),
          Text(
            'Building your plan...',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _PlanPage extends StatelessWidget {
  final Set<String> goals;
  final int minutes;
  final String experience;

  const _PlanPage({required this.goals, required this.minutes, required this.experience});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          const Text(
            'Your plan is ready',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 24),
          _SummaryRow(icon: Icons.track_changes, label: 'Focus', value: goals.join(', ')),
          _SummaryRow(icon: Icons.school_outlined, label: 'Starting point', value: experience),
          _SummaryRow(icon: Icons.schedule, label: 'Daily time', value: '$minutes minutes a day'),
          const SizedBox(height: 16),
          const Text(
            'You can change these answers later. Lessons open in order, one at a time.',
            style: TextStyle(fontSize: 15, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _SummaryRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF212121)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 14, color: Colors.black54)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
