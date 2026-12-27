/// An access token and the refresh token that renews it.
class Token {
  /// Creates a token pair.
  const Token({required this.accessToken, required this.refreshToken});

  /// The token sent with API requests.
  final String accessToken;

  /// The token used to get a new [accessToken].
  final String refreshToken;
}
