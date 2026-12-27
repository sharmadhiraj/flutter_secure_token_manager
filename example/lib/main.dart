import 'package:example/fake_auth_server.dart';
import 'package:example/home_screen.dart';
import 'package:example/profile_api.dart';
import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final FlutterSecureTokenManager tokenManager = FlutterSecureTokenManager();
  final FakeAuthServer server = FakeAuthServer(await tokenManager.getToken());
  tokenManager.onTokenExpired = server.refresh;
  runApp(TokenManagerExampleApp(server: server));
}

class TokenManagerExampleApp extends StatelessWidget {
  const TokenManagerExampleApp({required this.server, super.key});

  static const Color _seedColor = Color(0xFF3949AB);

  final FakeAuthServer server;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Secure Token Manager",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: _seedColor),
      darkTheme: ThemeData(
        colorSchemeSeed: _seedColor,
        brightness: Brightness.dark,
      ),
      home: HomeScreen(server: server, api: ProfileApi(server)),
    );
  }
}
