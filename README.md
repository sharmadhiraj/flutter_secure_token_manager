# Flutter Secure Token Manager

Flutter package that keeps access and refresh tokens in secure storage and refreshes an expired access token once, however many requests are waiting for it. Works with dio, http or any other client.

## How it works

Requests that find the token expired wait for the same refresh, then all continue with the new token.

![Five requests with an expired token share one refresh and all continue with the new token](https://raw.githubusercontent.com/sharmadhiraj/flutter_secure_token_manager/main/screenshots/refresh_flow.png)

## Demo

The example app, running against a fake login server: the server rejects the token, five requests trigger one refresh, then the session is revoked.

**[Try it in the browser](https://sharmadhiraj.github.io/flutter_secure_token_manager/)** or run [`example/`](https://github.com/sharmadhiraj/flutter_secure_token_manager/tree/main/example) on a phone.

<img src="https://raw.githubusercontent.com/sharmadhiraj/flutter_secure_token_manager/main/screenshots/demo.gif" width="260" alt="Example app: five rejected requests, one token refresh, five successful responses">

## Install

```bash
flutter pub add flutter_secure_token_manager
```

Android needs API 24 or newer.

## Use

```dart
import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';

final tokenManager = FlutterSecureTokenManager(); // always the same instance

// Once, at app start
tokenManager.onTokenExpired = (refreshToken) => myApi.refresh(refreshToken); // returns a Token
tokenManager.onSessionExpired = () => openLoginScreen();

// After login
await tokenManager.setToken(
  token: Token(accessToken: accessToken, refreshToken: refreshToken),
);

// Before each request: refreshed first when it has expired
final accessToken = await tokenManager.getAccessToken();

// On logout
await tokenManager.clearToken();
```

In `onTokenExpired`, throw `SessionExpiredException` when the server rejects the refresh token: the tokens are cleared and `onSessionExpired` is called. Any other error, such as no connection, keeps the tokens.

Recipes that also retry after a 401: [dio](https://github.com/sharmadhiraj/flutter_secure_token_manager/blob/main/docs/dio.md), [http](https://github.com/sharmadhiraj/flutter_secure_token_manager/blob/main/docs/http.md).

## API

| Member | What it does |
|---|---|
| `getAccessToken()` | Valid access token, refreshed first when expired |
| `refreshAccessToken({rejectedToken})` | Refresh now, for example after a 401 |
| `setToken({token})`, `clearToken()` | Store or delete the token pair |
| `getToken()`, `getRefreshToken()`, `hasToken()` | Read what is stored |
| `onTokenExpired` | Your refresh call, returns the new `Token` |
| `onSessionExpired` | Called once the session has ended |
| `refreshBeforeExpiry` | How early a JWT is refreshed, 30 seconds by default |
| `isTokenExpired` | Your own expiry check, needed when tokens are not JWTs |

## Good to know

- `getAccessToken()` throws when no token is stored or the refresh fails.
- On iOS the keychain outlives the app: tokens can still be there after a reinstall.

Upgrading from 1.x: see the [changelog](https://github.com/sharmadhiraj/flutter_secure_token_manager/blob/main/CHANGELOG.md).

## License

[MIT](LICENSE)

---

Built by [Dhiraj Sharma](https://sharmadhiraj.com/), a software engineer building mobile apps, APIs and AI agents. Let's connect on
[LinkedIn](https://www.linkedin.com/in/dhiraj-sharma-84b7ba138/).
