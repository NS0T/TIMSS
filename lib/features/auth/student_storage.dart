import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'student_profile.dart';

class StudentStorage {
  static const _profileKey = 'student_profile_v1';

  Future<StudentProfile?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_profileKey);
    if (encoded == null) return null;
    try {
      final json = jsonDecode(encoded) as Map<String, dynamic>;
      return StudentProfile.fromJson(json);
    } on FormatException {
      await prefs.remove(_profileKey);
      return null;
    } on TypeError {
      await prefs.remove(_profileKey);
      return null;
    }
  }

  Future<void> saveProfile(StudentProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  Future<void> clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
  }
}
