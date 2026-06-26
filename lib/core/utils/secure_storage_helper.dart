import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:lms/core/constants/app_constants.dart';

class SecureStorageHelper {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  /// Saves the session token
  static Future<void> saveSessionToken(String token) async {
    await _storage.write(key: AppConstants.secureSessionTokenKey, value: token);
  }

  /// Gets the session token
  static Future<String?> getSessionToken() async {
    return await _storage.read(key: AppConstants.secureSessionTokenKey);
  }

  /// Saves the user ID
  static Future<void> saveUserId(String userId) async {
    await _storage.write(key: AppConstants.secureUserIdKey, value: userId);
  }

  /// Gets the user ID
  static Future<String?> getUserId() async {
    return await _storage.read(key: AppConstants.secureUserIdKey);
  }

  /// Deletes session and user information (logout)
  static Future<void> clearAuthData() async {
    await _storage.delete(key: AppConstants.secureSessionTokenKey);
    await _storage.delete(key: AppConstants.secureUserIdKey);
  }

  /// Checks if a session is currently active
  static Future<bool> hasActiveSession() async {
    final token = await getSessionToken();
    return token != null && token.isNotEmpty;
  }
}
