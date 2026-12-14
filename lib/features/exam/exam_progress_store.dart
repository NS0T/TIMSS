import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Saves in-progress exam sessions on the device so leaving the exam and
/// coming back resumes the same questions, answers, flags, and position.
class ExamProgressStore {
  const ExamProgressStore();

  static const _prefix = 'exam_progress_';

  String _key(String examId) => '$_prefix$examId';

  Future<Map<String, dynamic>?> load(String examId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(examId));
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String examId, Map<String, dynamic> progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(examId), jsonEncode(progress));
  }

  Future<void> clear(String examId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(examId));
  }

  /// Called on logout so the next student on this device starts clean.
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().where((key) => key.startsWith(_prefix))) {
      await prefs.remove(key);
    }
  }
}
