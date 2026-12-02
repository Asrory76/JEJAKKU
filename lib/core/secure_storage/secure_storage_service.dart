import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure storage service for sensitive data like tokens
/// Implements platform-specific secure storage using flutter_secure_storage
/// @author Developer mobile
/// @category core/services
class SecureStorageService {
  SecureStorageService._();
  static final SecureStorageService _instance = SecureStorageService._();

  /// Singleton instance for secure storage
  factory SecureStorageService() => _instance;

  /// Secure storage instance with Android encrypted preferences
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  /// Storage keys
  static const String _keyToken = 'auth_token';
  static const String _keyRefreshToken = 'refresh_token';

  /// Save authentication token securely
  Future<void> saveTokenPair({
    required String accessToken,
    String? refreshToken,
  }) async {
    await _storage.write(
      key: _keyToken,
      value: accessToken,
    );

    if (refreshToken != null) {
      await _storage.write(
        key: _keyRefreshToken,
        value: refreshToken,
      );
    }
  }

  /// Get access token
  Future<String?> getAccessToken() async {
    return await _storage.read(key: _keyToken);
  }

  /// Get refresh token
  Future<String?> getRefreshToken() async {
    return await _storage.read(key: _keyRefreshToken);
  }

  /// Remove authentication tokens (logout)
  Future<void> removeAuthCreds() async {
    await _storage.delete(key: _keyToken);
    await _storage.delete(key: _keyRefreshToken);
  }

  /// Clear all secure storage (reset)
  Future<void> clearAll() async {
    await _storage.deleteAll();
  }
}