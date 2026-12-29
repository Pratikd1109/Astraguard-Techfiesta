import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecurePrefManager {
  static const _storage = FlutterSecureStorage();

  static const String keyToken = "jwt_token";
  static const String keyDeveloperMode = "developer_mode_enabled";
  static const String keyNightMode = "night_mode_enabled";

  Future<void> saveToken(String token) async {
    await _storage.write(key: keyToken, value: token);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: keyToken);
  }

  Future<void> setDeveloperMode(bool enabled) async {
    await _storage.write(
        key: keyDeveloperMode, value: enabled.toString());
  }

  Future<bool> isDeveloperModeEnabled() async {
    String? value = await _storage.read(key: keyDeveloperMode);
    return value == "true";
  }

  Future<void> setNightMode(bool enabled) async {
    await _storage.write(
        key: keyNightMode, value: enabled.toString());
  }

  Future<bool> isNightModeEnabled() async {
    String? value = await _storage.read(key: keyNightMode);
    return value == "true";
  }

  Future<void> clearData() async {
    await _storage.deleteAll();
  }
}
