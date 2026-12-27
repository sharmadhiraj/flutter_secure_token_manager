import 'package:example/fake_auth_server.dart';
import 'package:example/main.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets("one refresh serves five rejected requests", (tester) async {
    tester.view
      ..physicalSize = const Size(320, 640)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    FlutterSecureStorage.setMockInitialValues({});
    final FakeAuthServer server = FakeAuthServer();
    FlutterSecureTokenManager().onTokenExpired = server.refresh;
    await tester.pumpWidget(TokenManagerExampleApp(server: server));
    await tester.pumpAndSettle();

    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    await tap("Log in");
    await tap("Reject access token");
    await tap("Send 5 requests");
    expect(find.text("Refresh requests: 1"), findsOneWidget);
    expect(
      find.text("Responses: 200, 200, 200, 200, 200 (token refreshes: 1)"),
      findsOneWidget,
    );

    await tap("Revoke session");
    await tap("Send 5 requests");
    expect(find.text("Logged out"), findsOneWidget);
    expect(find.text("Session expired, tokens cleared"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
