import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'ads/ads_manager.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Reads CONTENT_URL and other settings from the .env file.
  await dotenv.load(fileName: '.env', isOptional: true);
  await AdsManager.init();

  // App open ad: shown once, when the app first starts. Not shown again when the
  // screen turns off and on or the app returns from the background.
  AdsManager.loadAppOpen(showWhenLoaded: true);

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
