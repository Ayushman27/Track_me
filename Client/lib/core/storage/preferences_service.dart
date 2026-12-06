import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  // SharedPreferences must be initialised before use.
  // The instance is injected at startup from main.dart if needed,
  // or lazily via AsyncNotifier pattern in Sprint 2.
  return PreferencesService();
});

/// Wraps [SharedPreferences] for non-sensitive user preferences.
/// Do NOT store tokens or PII here — use [SecureStorageService] instead.
class PreferencesService {
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // ── String ─────────────────────────────────────────────────
  Future<String?> getString(String key) async {
    final prefs = await _instance;
    return prefs.getString(key);
  }

  Future<bool> setString(String key, String value) async {
    final prefs = await _instance;
    return prefs.setString(key, value);
  }

  // ── Bool ───────────────────────────────────────────────────
  Future<bool?> getBool(String key) async {
    final prefs = await _instance;
    return prefs.getBool(key);
  }

  Future<bool> setBool(String key, {required bool value}) async {
    final prefs = await _instance;
    return prefs.setBool(key, value);
  }

  // ── Int ────────────────────────────────────────────────────
  Future<int?> getInt(String key) async {
    final prefs = await _instance;
    return prefs.getInt(key);
  }

  Future<bool> setInt(String key, int value) async {
    final prefs = await _instance;
    return prefs.setInt(key, value);
  }

  // ── Double ─────────────────────────────────────────────────
  Future<double?> getDouble(String key) async {
    final prefs = await _instance;
    return prefs.getDouble(key);
  }

  Future<bool> setDouble(String key, double value) async {
    final prefs = await _instance;
    return prefs.setDouble(key, value);
  }

  // ── Remove ─────────────────────────────────────────────────
  Future<bool> remove(String key) async {
    final prefs = await _instance;
    return prefs.remove(key);
  }

  /// Clears all SharedPreferences. Use with caution.
  Future<bool> clear() async {
    final prefs = await _instance;
    return prefs.clear();
  }

  Future<bool> containsKey(String key) async {
    final prefs = await _instance;
    return prefs.containsKey(key);
  }
}
