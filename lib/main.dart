import 'package:flutter/material.dart';

import 'onboarding.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const LearnComputerBasicApp());
}

class LearnComputerBasicApp extends StatelessWidget {
  const LearnComputerBasicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Learn Computer Basics',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF212121)),
        useMaterial3: true,
      ),
      home: const _Root(),
    );
  }
}

/// Screen 1: onboarding. Once the plan is created, screen 2: home.
class _Root extends StatefulWidget {
  const _Root();

  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  PlanAnswers? _plan;

  @override
  Widget build(BuildContext context) {
    if (_plan == null) {
      return OnboardingFlow(onFinished: (answers) => setState(() => _plan = answers));
    }
    return HomeScreen(plan: _plan);
  }
}
