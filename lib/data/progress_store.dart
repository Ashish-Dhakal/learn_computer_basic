import 'package:shared_preferences/shared_preferences.dart';

/// The user's progress and certificate, stored only on this device.
/// Nothing is sent to a server.
class ProgressStore {
  ProgressStore._();

  static const _doneKey = 'completed_chapters';
  static const _finalKey = 'final_test_passed';
  static const _certNameKey = 'certificate_name';
  static const _certDateKey = 'certificate_issued_at';
  static const _certIdKey = 'certificate_id';

  /// Chapter ids whose chapter quiz was passed.
  static Future<Set<String>> completedChapters() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_doneKey) ?? const <String>[]).toSet();
  }

  static Future<void> markChapterCompleted(String chapterId) async {
    final prefs = await SharedPreferences.getInstance();
    final done = (prefs.getStringList(_doneKey) ?? const <String>[]).toSet()..add(chapterId);
    await prefs.setStringList(_doneKey, done.toList());
  }

  static Future<bool> finalTestPassed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_finalKey) ?? false;
  }

  static Future<void> markFinalTestPassed() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_finalKey, true);
  }

  /// The certificate issued on this device, or null if none has been generated yet.
  static Future<IssuedCertificate?> certificate() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(_certNameKey);
    final date = prefs.getString(_certDateKey);
    final id = prefs.getString(_certIdKey);
    if (name == null || date == null || id == null) return null;
    return IssuedCertificate(
      name: name,
      issuedAt: DateTime.parse(date),
      id: id,
    );
  }

  /// Saves the certificate. It is written once; later calls are ignored so the
  /// certificate can never be regenerated.
  static Future<IssuedCertificate> issueCertificate(IssuedCertificate cert) async {
    final existing = await certificate();
    if (existing != null) return existing;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_certNameKey, cert.name);
    await prefs.setString(_certDateKey, cert.issuedAt.toIso8601String());
    await prefs.setString(_certIdKey, cert.id);
    return cert;
  }
}

class IssuedCertificate {
  final String name;
  final DateTime issuedAt;
  final String id;

  const IssuedCertificate({required this.name, required this.issuedAt, required this.id});
}
