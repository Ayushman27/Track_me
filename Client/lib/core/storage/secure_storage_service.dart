import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

/// Wraps [FlutterSecureStorage] (Keychain on iOS, Keystore on Android).
/// All sensitive tokens and credentials are stored here — never in SharedPreferences.
///
/// Configured with:
/// - iOS: accessibility kSecAttrAccessibleWhenUnlockedThisDeviceOnly
/// - Android: EncryptedSharedPreferences with AES-256
class SecureStorageService {
  SecureStorageService() : _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  final FlutterSecureStorage _storage;

  /// Reads a value. Returns null if the key doesn't exist.
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  /// Writes a value.
  Future<void> write(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  /// Deletes a single key.
  Future<void> delete(String key) async {
    await _storage.delete(key: key);
  }

  /// Deletes ALL keys — used on logout to fully clear session.
  Future<void> deleteAll() async {
    await _storage.deleteAll();
  }

  /// Reads all stored key-value pairs.
  Future<Map<String, String>> readAll() async {
    return _storage.readAll();
  }

  /// Checks whether a key exists.
  Future<bool> containsKey(String key) async {
    return _storage.containsKey(key: key);
  }
}
