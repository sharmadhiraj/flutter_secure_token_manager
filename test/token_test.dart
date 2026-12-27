import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';
import 'package:flutter_test/flutter_test.dart';

String _jwt(Object? payload) {
  final String encoded = base64Url
      .encode(utf8.encode(jsonEncode(payload)))
      .replaceAll("=", "");
  return "header.$encoded.signature";
}

String _jwtExpiringIn(Duration duration) =>
    _jwt({"exp": DateTime.now().add(duration).millisecondsSinceEpoch ~/ 1000});

void main() {
  final FlutterSecureTokenManager manager = FlutterSecureTokenManager();

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await manager.clearToken();
  });

  test("stores, reads and clears the token pair", () async {
    expect(await manager.hasToken(), isFalse);
    expect(await manager.getToken(), isNull);
    expect(await manager.getRefreshToken(), isNull);

    await manager.setToken(
      token: const Token(accessToken: "access", refreshToken: "refresh"),
    );
    final Token? token = await manager.getToken();
    expect(token?.accessToken, "access");
    expect(token?.refreshToken, "refresh");
    expect(await manager.getRefreshToken(), "refresh");
    expect(await manager.getAccessToken(), "access");

    await manager.clearToken();
    expect(await manager.hasToken(), isFalse);
    await expectLater(manager.getAccessToken(), throwsException);
  });

  test("reads tokens saved by 1.x", () async {
    FlutterSecureStorage.setMockInitialValues({
      "fstm_access_token": "access",
      "fstm_refresh_token": "refresh",
    });
    expect(await manager.getAccessToken(), "access");
  });

  test("reads the expiry of a JWT", () async {
    expect(await manager.isTokenExpired(null), isTrue);
    expect(
      await manager.isTokenExpired(_jwtExpiringIn(const Duration(hours: 1))),
      isFalse,
    );
    expect(
      await manager.isTokenExpired(_jwtExpiringIn(const Duration(hours: -1))),
      isTrue,
    );
  });

  test("refreshes shortly before the expiry", () async {
    final String accessToken = _jwtExpiringIn(const Duration(seconds: 20));
    expect(await manager.isTokenExpired(accessToken), isTrue);

    manager.refreshBeforeExpiry = Duration.zero;
    addTearDown(
      () => manager.refreshBeforeExpiry = const Duration(seconds: 30),
    );
    expect(await manager.isTokenExpired(accessToken), isFalse);
  });

  test("treats tokens without a readable expiry as valid", () async {
    for (final String accessToken in [
      "opaque",
      "not.a.jwt",
      _jwt({"sub": 1}),
      _jwt({"exp": "soon"}),
      _jwt([1]),
    ]) {
      expect(await manager.isTokenExpired(accessToken), isFalse);
    }
  });
}
