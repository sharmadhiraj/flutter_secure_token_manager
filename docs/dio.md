# Use with dio

Adds the access token to every request, and after a 401 refreshes it and retries once.

```dart
import 'package:dio/dio.dart';
import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._dio);

  static const _retriedKey = "retried";

  final Dio _dio;
  final _tokenManager = FlutterSecureTokenManager();

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final accessToken = await _tokenManager.getAccessToken();
      options.headers["Authorization"] = "Bearer $accessToken";
      handler.next(options);
    } catch (error) {
      handler.reject(DioException(requestOptions: options, error: error));
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final authorization = options.headers["Authorization"];
    if (err.response?.statusCode != 401 ||
        authorization is! String ||
        options.extra[_retriedKey] == true) {
      return handler.next(err);
    }
    try {
      await _tokenManager.refreshAccessToken(
        rejectedToken: authorization.replaceFirst("Bearer ", ""),
      );
      options.extra[_retriedKey] = true;
      handler.resolve(await _dio.fetch<dynamic>(options));
    } on DioException catch (error) {
      handler.next(error);
    } catch (_) {
      handler.next(err);
    }
  }
}
```

```dart
final dio = Dio(BaseOptions(baseUrl: "https://api.example.com"));
dio.interceptors.add(AuthInterceptor(dio));
```

Use a second `Dio` without the interceptor for login and refresh:

```dart
final authDio = Dio(BaseOptions(baseUrl: "https://api.example.com"));

FlutterSecureTokenManager().onTokenExpired = (refreshToken) async {
  try {
    final response = await authDio.post<Map<String, dynamic>>(
      "/auth/refresh",
      data: {"refresh_token": refreshToken},
    );
    return Token(
      accessToken: response.data!["access_token"] as String,
      refreshToken: response.data!["refresh_token"] as String,
    );
  } on DioException catch (error) {
    if (error.response?.statusCode == 401) throw const SessionExpiredException();
    rethrow;
  }
};
```

A `FormData` body can be sent only once: build a new one before a retry.
