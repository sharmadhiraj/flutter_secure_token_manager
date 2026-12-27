# Changelog

## 2.0.0

- Fix a late caller refreshing a second time with the old refresh token
- Fix a logout during a refresh bringing the session back
- Fix an unhandled error when a refresh fails
- Add `refreshAccessToken` for a refresh after a 401
- Add `SessionExpiredException` and `onSessionExpired` for a rejected refresh token
- Refresh JWTs 30 seconds before they expire, change it with `refreshBeforeExpiry`
- Add dio and http recipes
- Raise the minimums to Flutter 3.35 and Android API 24

Migrating from 1.x:

- Import only `package:flutter_secure_token_manager/flutter_secure_token_manager.dart`, it now includes `Token`
- Release your app with 1.0.0 before 2.0.0 if it still uses 0.0.x: `flutter_secure_storage` 11 cannot read Android data written before its version 10

## 1.0.0

* Stable release.
* Serialised concurrent token refresh: simultaneous callers wait on a single refresh rather than triggering multiple.
* Added `isTokenExpired` override for non-JWT tokens.
* Upgraded all dependencies to latest versions.

## 0.0.2

* Upgrade dependencies to latest versions for improved performance and security.

## 0.0.1

* Initial release: securely store and manage access and refresh tokens with automatic refresh on expiration.
