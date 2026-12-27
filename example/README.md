# Example

One screen that shows what `flutter_secure_token_manager` does. A fake login server is built in, so it runs offline on Android, iOS and web.

```bash
flutter run
```

| Button | What you see |
|---|---|
| Log in | The token pair goes into secure storage and is still there after a restart |
| Reject access token, then Send 5 requests | Five 401 responses, one refresh, five 200 responses |
| Revoke session, then Send 5 requests | The refresh is rejected, the tokens are cleared, back to logged out |

- `lib/profile_api.dart`: a request that retries after a 401
- `lib/fake_auth_server.dart`: replace it with your backend
