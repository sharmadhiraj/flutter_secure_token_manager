import 'dart:convert';

import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';

/// Stands in for a real backend, so the example runs offline.
class FakeAuthServer {
  FakeAuthServer([this._activeToken]);

  static const Duration _responseTime = Duration(milliseconds: 700);
  static const Duration _tokenLifetime = Duration(hours: 1);

  Token? _activeToken;
  bool _isAccessTokenRejected = false;
  int _issuedTokens = 0;
  int refreshRequests = 0;

  Future<Token> login() async {
    await Future<void>.delayed(_responseTime);
    return _issueToken();
  }

  Future<Token> refresh(String refreshToken) async {
    refreshRequests++;
    await Future<void>.delayed(_responseTime);
    if (refreshToken != _activeToken?.refreshToken) {
      throw const SessionExpiredException();
    }
    return _issueToken();
  }

  Future<int> getProfile(String accessToken) async {
    await Future<void>.delayed(_responseTime);
    final bool isAccepted =
        !_isAccessTokenRejected && accessToken == _activeToken?.accessToken;
    return isAccepted ? 200 : 401;
  }

  void rejectAccessToken() => _isAccessTokenRejected = true;

  void revokeSession() => _activeToken = null;

  Token _issueToken() {
    _issuedTokens++;
    _isAccessTokenRejected = false;
    final DateTime issuedAt = DateTime.now();
    final String payload = base64Url.encode(
      utf8.encode(
        jsonEncode({
          "jti": _issuedTokens,
          "exp":
              issuedAt.add(_tokenLifetime).millisecondsSinceEpoch ~/
              Duration.millisecondsPerSecond,
        }),
      ),
    );
    return _activeToken = Token(
      accessToken: "header.$payload.signature",
      refreshToken: "refresh-${issuedAt.microsecondsSinceEpoch}",
    );
  }
}
