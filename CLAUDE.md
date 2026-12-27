# flutter_secure_token_manager

Flutter package (no native code) that stores an access and refresh token pair and refreshes the access token once for all callers.

## Commands

```bash
flutter analyze && flutter test                    # package
cd example && flutter analyze && flutter test      # example
dart format lib test example/lib example/test
```

## Layout

- `lib/flutter_secure_token_manager.dart`: exports only, everything else is in `lib/src/`
- `lib/src/flutter_secure_token_manager.dart`: the public class and the refresh logic
- `lib/src/token_storage.dart`: reads and writes the pair, one operation at a time
- `lib/src/jwt.dart`: reads the `exp` claim
- `example/`: one screen with a fake login server, also the web demo on GitHub Pages
- `docs/`: dio and http recipes

## Rules

- Storage keys `fstm_access_token` and `fstm_refresh_token` never change: installed apps have tokens under them.
- All callers wait on `_ongoingRefresh`. It is one future, so an error reaches every caller and nobody else.
- `_session` changes on `setToken` and `clearToken`. A refresh that started before must not write or clear after it.
- Only `SessionExpiredException` clears tokens, never a network error.
- A change to the public API updates the README table, `llms.txt`, `CHANGELOG.md` and the recipes.
