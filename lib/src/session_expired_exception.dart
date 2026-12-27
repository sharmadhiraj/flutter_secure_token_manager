/// Throw this from `onTokenExpired` when the server rejects the refresh token.
///
/// The stored tokens are cleared and `onSessionExpired` is called. Any other
/// error, such as a lost connection, keeps the tokens for a later attempt.
class SessionExpiredException implements Exception {
  /// Creates the exception.
  const SessionExpiredException();

  @override
  String toString() =>
      "SessionExpiredException: the refresh token is no longer valid.";
}
