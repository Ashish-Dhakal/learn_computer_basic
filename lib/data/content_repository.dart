import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/content.dart';

/// Loads course content.
/// live: from CONTENT_URL in .env. test: from the bundled assets/data/chapters.json.
class ContentRepository {
  static const _bundledPath = 'assets/data/chapters.json';

  Future<CourseContent> load() async {
    final raw = AppConfig.isLive ? await _fetchRemote() : await rootBundle.loadString(_bundledPath);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return CourseContent.fromJson(json);
  }

  Future<String> _fetchRemote() async {
    final url = AppConfig.contentUrl;
    if (url.isEmpty) {
      throw StateError('CONTENT_URL is not set in .env (needed when ENVIRONMENT=live).');
    }
    final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw StateError('Content request failed (HTTP ${response.statusCode}).');
    }
    return utf8.decode(response.bodyBytes);
  }
}
