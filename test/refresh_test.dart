import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final FlutterSecureTokenManager manager = FlutterSecureTokenManager();

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    manager.isTokenExpired = (accessToken) async => accessToken == "expired";
    await manager.setToken(
      token: const Token(accessToken: "expired", refreshToken: "refresh-1"),
    );
  });

  test("a caller that checked expiry late does not refresh again", () async {
    final List<String> usedRefreshTokens = [];
    final Completer<void> slowCheck = Completer<void>();
    int checks = 0;
    manager
      ..isTokenExpired = (accessToken) async {
        if (++checks == 1) await slowCheck.future;
        return accessToken == "expired";
      }
      ..onTokenExpired = (refreshToken) async {
        usedRefreshTokens.add(refreshToken);
        return const Token(accessToken: "fresh", refreshToken: "refresh-2");
      };

    final Future<String> lateCaller = manager.getAccessToken();
    await pumpEventQueue();
    expect(await manager.getAccessToken(), "fresh");
    slowCheck.complete();

    expect(await lateCaller, "fresh");
    expect(usedRefreshTokens, ["refresh-1"]);
  });

  test("clearing the token during a refresh keeps it cleared", () async {
    final Completer<Token> response = Completer<Token>();
    manager.onTokenExpired = (_) => response.future;

    final Future<void> caller = expectLater(
      manager.getAccessToken(),
      throwsException,
    );
    await pumpEventQueue();
    await manager.clearToken();
    response.complete(
      const Token(accessToken: "fresh", refreshToken: "refresh-2"),
    );

    await caller;
    expect(await manager.hasToken(), isFalse);
  });

  test("a failed refresh reports its error only to the caller", () async {
    final List<Object> unhandledErrors = [];
    await runZonedGuarded(() async {
      manager.onTokenExpired = (_) async => throw Exception("offline");
      await expectLater(manager.getAccessToken(), throwsException);
      await pumpEventQueue();
    }, (error, _) => unhandledErrors.add(error));

    expect(unhandledErrors, isEmpty);
    expect(await manager.hasToken(), isTrue);
  });

  test("concurrent callers share one refresh", () async {
    int refreshes = 0;
    manager.onTokenExpired = (_) async {
      refreshes++;
      return const Token(accessToken: "fresh", refreshToken: "refresh-2");
    };

    final List<String> accessTokens = await Future.wait([
      for (int i = 0; i < 5; i++) manager.getAccessToken(),
    ]);

    expect(accessTokens, List.filled(5, "fresh"));
    expect(refreshes, 1);
    expect(await manager.getRefreshToken(), "refresh-2");
  });

  test("a login during a refresh wins over the refreshed token", () async {
    final Completer<Token> response = Completer<Token>();
    manager.onTokenExpired = (_) => response.future;

    final Future<String> caller = manager.getAccessToken();
    await pumpEventQueue();
    await manager.setToken(
      token: const Token(accessToken: "new-login", refreshToken: "refresh-9"),
    );
    response.completeError(const SessionExpiredException());

    expect(await caller, "new-login");
    expect(await manager.getRefreshToken(), "refresh-9");
  });

  test("refreshAccessToken replaces a rejected token once", () async {
    int refreshes = 0;
    manager.onTokenExpired = (_) async {
      refreshes++;
      return Token(accessToken: "fresh-$refreshes", refreshToken: "refresh-2");
    };

    expect(
      await manager.refreshAccessToken(rejectedToken: "expired"),
      "fresh-1",
    );
    expect(
      await manager.refreshAccessToken(rejectedToken: "expired"),
      "fresh-1",
    );
    expect(await manager.refreshAccessToken(), "fresh-2");
  });

  test("a rejected refresh token clears the session", () async {
    int endedSessions = 0;
    manager
      ..onTokenExpired = ((_) async => throw const SessionExpiredException())
      ..onSessionExpired = () => endedSessions++;

    await expectLater(
      Future.wait([manager.getAccessToken(), manager.getAccessToken()]),
      throwsA(isA<SessionExpiredException>()),
    );

    expect(endedSessions, 1);
    expect(await manager.hasToken(), isFalse);
  });

  test("a failed refresh can be tried again", () async {
    manager.onTokenExpired = (_) async => throw Exception("offline");
    await expectLater(manager.getAccessToken(), throwsException);

    manager.onTokenExpired = (_) async =>
        const Token(accessToken: "fresh", refreshToken: "refresh-2");
    expect(await manager.getAccessToken(), "fresh");
  });

  test("an expired token without onTokenExpired throws", () async {
    manager.onTokenExpired = null;
    await expectLater(manager.getAccessToken(), throwsException);
  });
}
