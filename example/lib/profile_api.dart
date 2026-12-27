import 'package:example/fake_auth_server.dart';
import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';

class ProfileApi {
  const ProfileApi(this._server);

  final FakeAuthServer _server;

  /// Returns the status code, after one retry with a new token on a 401.
  Future<int> fetchProfile() async {
    final FlutterSecureTokenManager tokenManager = FlutterSecureTokenManager();
    final String accessToken = await tokenManager.getAccessToken();
    final int statusCode = await _server.getProfile(accessToken);
    if (statusCode != 401) return statusCode;
    return _server.getProfile(
      await tokenManager.refreshAccessToken(rejectedToken: accessToken),
    );
  }
}
