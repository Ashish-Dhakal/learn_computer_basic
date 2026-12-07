import 'package:flutter/material.dart';

import 'ads/ads_manager.dart';
import 'screens/splash_screen.dart';
import 'services/reminder_service.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AdsManager.init();
  await ReminderService.init();

  // App open ad: shown on launch, and again whenever the app returns to the foreground.
  AdsManager.loadAppOpen(showWhenLoaded: true);
  AppLifecycleListener(onResume: AdsManager.showAppOpenIfAvailable);

  runApp(const LearnComputerBasicApp());
}

class LearnComputerBasicApp extends StatelessWidget {
  const LearnComputerBasicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Learn Computer Basics',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      // Banner ad: placed under the navigator, so it stays at the bottom of every screen.
      builder: (context, child) => Column(
        children: [
          Expanded(child: child ?? const SizedBox.shrink()),
          const SafeArea(top: false, child: BannerAdView()),
        ],
      ),
      home: const SplashScreen(),
    );
  }
}
