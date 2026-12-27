# Use with http

Sends a request with the access token, and after a 401 refreshes it and retries once. The request is a function, because an `http` request can be sent only once.

```dart
import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';
import 'package:http/http.dart' as http;

Future<http.Response> sendWithToken(
  Future<http.Response> Function(Map<String, String> headers) send,
) async {
  final tokenManager = FlutterSecureTokenManager();
  final accessToken = await tokenManager.getAccessToken();
  final response = await send({"Authorization": "Bearer $accessToken"});
  if (response.statusCode != 401) return response;

  final newAccessToken = await tokenManager.refreshAccessToken(
    rejectedToken: accessToken,
  );
  return send({"Authorization": "Bearer $newAccessToken"});
}
```

```dart
final response = await sendWithToken(
  (headers) => http.get(Uri.parse("https://api.example.com/me"), headers: headers),
);
```

The refresh call:

```dart
FlutterSecureTokenManager().onTokenExpired = (refreshToken) async {
  final response = await http.post(
    Uri.parse("https://api.example.com/auth/refresh"),
    body: {"refresh_token": refreshToken},
  );
  if (response.statusCode == 401) throw const SessionExpiredException();
  if (response.statusCode != 200) throw Exception("Refresh failed: ${response.statusCode}");
  final json = jsonDecode(response.body) as Map<String, dynamic>;
  return Token(
    accessToken: json["access_token"] as String,
    refreshToken: json["refresh_token"] as String,
  );
};
```
