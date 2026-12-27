import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_token_manager/src/token.dart';

/// Reads and writes the token pair one operation at a time, so a read never
/// sees half of a write.
class TokenStorage {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _accessTokenKey = "fstm_access_token";
  static const String _refreshTokenKey = "fstm_refresh_token";

  Future<void> _lastOperation = Future.value();

  Future<Token?> read() => _runInOrder(() async {
    final String? accessToken = await _storage.read(key: _accessTokenKey);
    final String? refreshToken = await _storage.read(key: _refreshTokenKey);
    if (accessToken == null || refreshToken == null) return null;
    return Token(accessToken: accessToken, refreshToken: refreshToken);
  });

  Future<String?> readRefreshToken() =>
      _runInOrder(() => _storage.read(key: _refreshTokenKey));

  /// Skips the write when [isStillWanted] is false once its turn comes.
  Future<void> write(Token token, {bool Function()? isStillWanted}) =>
      _runInOrder(() async {
        if (isStillWanted != null && !isStillWanted()) return;
        await _storage.write(key: _accessTokenKey, value: token.accessToken);
        await _storage.write(key: _refreshTokenKey, value: token.refreshToken);
      });

  Future<void> clear() => _runInOrder(() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  });

  Future<T> _runInOrder<T>(Future<T> Function() operation) {
    final Future<T> result = _lastOperation.then((_) => operation());
    _lastOperation = result.then((_) {}, onError: (_) {});
    return result;
  }
}
