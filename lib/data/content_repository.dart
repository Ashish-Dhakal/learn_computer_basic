import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../models/content.dart';

/// Loads course content. Currently reads a static bundled JSON file;
/// swap the body for a network or database call later to make it dynamic.
class ContentRepository {
  static const _assetPath = 'assets/data/chapters.json';

  Future<CourseContent> load() async {
    final raw = await rootBundle.loadString(_assetPath);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return CourseContent.fromJson(json);
  }
}
