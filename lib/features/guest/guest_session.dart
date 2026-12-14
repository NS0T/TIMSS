import 'package:shared_preferences/shared_preferences.dart';

/// Remembers that the current session was started with "Sign in as a guest".
/// Guest sessions have no auth token and no backend account.
class GuestSessionStorage {
  const GuestSessionStorage();

  static const _key = 'guest_mode_v1';
  static const _nameKey = 'guest_name_v1';

  Future<bool> load() async =>
      (await SharedPreferences.getInstance()).getBool(_key) ?? false;

  /// The display name entered when starting the guest session, if any.
  /// Kept only on this device; guest sessions have no backend account.
  Future<String?> loadGuestName() async =>
      (await SharedPreferences.getInstance()).getString(_nameKey);

  Future<void> enable([String? guestName]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
    final name = guestName?.trim();
    if (name != null && name.isNotEmpty) {
      await prefs.setString(_nameKey, name);
    }
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.remove(_nameKey);
  }
}
