import 'package:flutter_secure_token_manager/src/jwt.dart';
import 'package:flutter_secure_token_manager/src/session_expired_exception.dart';
import 'package:flutter_secure_token_manager/src/token.dart';
import 'package:flutter_secure_token_manager/src/token_storage.dart';

/// Stores the token pair and returns a valid access token on demand.
///
/// Every `FlutterSecureTokenManager()` call returns the same instance.
class FlutterSecureTokenManager {
  /// Returns the shared instance.
  factory FlutterSecureTokenManager() => _instance;

  FlutterSecureTokenManager._();

  static final FlutterSecureTokenManager _instance =
      FlutterSecureTokenManager._();

  final TokenStorage _storage = TokenStorage();
  Future<String>? _ongoingRefresh;

  /// Changes on every [setToken] and [clearToken], so a refresh that started
  /// before one of them cannot overwrite it.
  int _session = 0;

  /// Gets a new [Token] from your server with the given refresh token.
  ///
  /// Throw [SessionExpiredException] when the server rejects the refresh token.
  Future<Token> Function(String refreshToken)? onTokenExpired;

  /// Called after the tokens were cleared because of a
  /// [SessionExpiredException], for example to open the login screen.
  void Function()? onSessionExpired;

  /// How long before its expiry a JWT access token is refreshed.
  Duration refreshBeforeExpiry = const Duration(seconds: 30);

  /// Whether an access token needs a refresh.
  ///
  /// By default reads the `exp` claim of a JWT and treats any other token as
  /// valid. Replace it when your tokens are not JWTs.
  late Future<bool> Function(String? accessToken) isTokenExpired =
      _isJwtExpired;

  /// Stores [token], for example after login.
  Future<void> setToken({required Token token}) {
    _session++;
    return _storage.write(token);
  }

  /// The stored token pair as it is, or null when there is none.
  Future<Token?> getToken() => _storage.read();

  /// The stored refresh token, or null when there is none.
  Future<String?> getRefreshToken() => _storage.readRefreshToken();

  /// Whether a token pair is stored.
  Future<bool> hasToken() async => await getToken() != null;

  /// Deletes the stored tokens, for example on logout.
  Future<void> clearToken() {
    _session++;
    return _storage.clear();
  }

  /// Returns a valid access token, refreshing it first when it has expired.
  ///
  /// Concurrent callers share one refresh. Throws when no token is stored,
  /// when [onTokenExpired] is not set, or when it fails.
  Future<String> getAccessToken() async {
    final Future<String>? ongoingRefresh = _ongoingRefresh;
    if (ongoingRefresh != null) return ongoingRefresh;
    final Token token = await _readStoredToken();
    if (!await isTokenExpired(token.accessToken)) return token.accessToken;
    return refreshAccessToken(rejectedToken: token.accessToken);
  }

  /// Refreshes the access token even when it has not expired, for example
  /// after the server answered 401.
  ///
  /// Pass the access token of the failed request as [rejectedToken]: when it
  /// was already replaced, the stored one is returned without a new refresh.
  Future<String> refreshAccessToken({String? rejectedToken}) =>
      _ongoingRefresh ??= _refresh(rejectedToken).whenComplete(() {
        _ongoingRefresh = null;
      });

  Future<String> _refresh(String? rejectedToken) async {
    final int session = _session;
    final Token token = await _readStoredToken();
    if (rejectedToken != null && rejectedToken != token.accessToken) {
      return token.accessToken;
    }
    final Future<Token> Function(String)? requestToken = onTokenExpired;
    if (requestToken == null) {
      throw Exception("Set onTokenExpired before an access token expires.");
    }
    try {
      final Token newToken = await requestToken(token.refreshToken);
      await _storage.write(newToken, isStillWanted: () => session == _session);
    } catch (error) {
      if (session == _session) {
        if (error is SessionExpiredException) await _endSession();
        rethrow;
      }
    }
    return (await _readStoredToken()).accessToken;
  }

  Future<void> _endSession() async {
    await clearToken();
    onSessionExpired?.call();
  }

  Future<Token> _readStoredToken() async {
    final Token? token = await _storage.read();
    if (token == null) {
      throw Exception("No token stored. Call setToken after login.");
    }
    return token;
  }

  Future<bool> _isJwtExpired(String? accessToken) async {
    if (accessToken == null) return true;
    final DateTime? expiry = jwtExpiry(accessToken);
    return expiry != null &&
        !DateTime.now().add(refreshBeforeExpiry).isBefore(expiry);
  }
}
