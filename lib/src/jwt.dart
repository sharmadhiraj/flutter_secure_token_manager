import 'dart:convert';

/// The `exp` claim of a JWT, or null when [token] is not a JWT or has none.
DateTime? jwtExpiry(String token) {
  final List<String> parts = token.split(".");
  if (parts.length != 3) return null;
  try {
    final Object? payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    final Object? expiry = payload is Map ? payload["exp"] : null;
    if (expiry is! num) return null;
    return DateTime.fromMillisecondsSinceEpoch((expiry * 1000).round());
  } on FormatException {
    return null;
  }
}
