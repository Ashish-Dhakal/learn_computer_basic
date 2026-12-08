import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Environment switch from .env (ENVIRONMENT=live or test).
///
/// live: content loads from CONTENT_URL and live AdMob IDs are used.
/// test: content is read from the bundled JSON and images, and Google's test ads are used.
class AppConfig {
  AppConfig._();

  static bool get isLive =>
      (dotenv.env['ENVIRONMENT'] ?? 'test').trim().toLowerCase() == 'live';

  static String get contentUrl => dotenv.env['CONTENT_URL']?.trim() ?? '';

  /// A live AdMob key from .env. Returns [testId] in test mode, or when the key is empty.
  static String adId(String key, String testId) {
    if (!isLive) return testId;
    final value = dotenv.env[key]?.trim();
    return (value == null || value.isEmpty) ? testId : value;
  }
}
