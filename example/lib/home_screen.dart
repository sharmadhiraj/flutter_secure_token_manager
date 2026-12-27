import 'package:example/fake_auth_server.dart';
import 'package:example/profile_api.dart';
import 'package:example/source_credit.dart';
import 'package:flutter_secure_token_manager/flutter_secure_token_manager.dart';
import 'package:material_ui/material_ui.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({required this.server, required this.api, super.key});

  final FakeAuthServer server;
  final ProfileApi api;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _parallelRequests = 5;
  static const double _maxContentWidth = 560;

  final FlutterSecureTokenManager _tokenManager = FlutterSecureTokenManager();
  final List<String> _events = [];
  bool _isLoggedIn = false;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _tokenManager.onSessionExpired = () =>
        _addEvent("Session expired, tokens cleared");
    _restoreSession();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Secure Token Manager")),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList.list(
                    children: [
                      _buildSession(),
                      const SizedBox(height: 16),
                      _buildActions(),
                      const SizedBox(height: 24),
                      ..._events.reversed.map(_buildEvent),
                    ],
                  ),
                ),
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SourceCredit(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSession() {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(_isLoggedIn ? Icons.lock_open : Icons.lock_outline),
        title: Text(_isLoggedIn ? "Logged in" : "Logged out"),
        subtitle: Text("Refresh requests: ${widget.server.refreshRequests}"),
        trailing: _isBusy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : null,
      ),
    );
  }

  Widget _buildActions() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _isLoggedIn
          ? [
              _buildAction("Send $_parallelRequests requests", _sendRequests),
              _buildAction("Reject access token", _rejectAccessToken),
              _buildAction("Revoke session", _revokeSession),
              _buildAction("Log out", _logOut),
            ]
          : [_buildAction("Log in", _logIn)],
    );
  }

  Widget _buildAction(String label, Future<void> Function() action) {
    return FilledButton.tonal(
      onPressed: _isBusy ? null : () => _run(action),
      child: Text(label),
    );
  }

  Widget _buildEvent(String event) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text(event),
    );
  }

  Future<void> _restoreSession() => _run(() async {
    if (await _tokenManager.hasToken()) {
      _addEvent("Tokens restored from secure storage");
    }
  });

  Future<void> _logIn() async {
    await _tokenManager.setToken(token: await widget.server.login());
    _addEvent("Logged in, tokens stored");
  }

  Future<void> _sendRequests() async {
    final int refreshesBefore = widget.server.refreshRequests;
    try {
      final List<int> statusCodes = await Future.wait([
        for (int i = 0; i < _parallelRequests; i++) widget.api.fetchProfile(),
      ]);
      final int refreshes = widget.server.refreshRequests - refreshesBefore;
      _addEvent(
        "Responses: ${statusCodes.join(", ")} (token refreshes: $refreshes)",
      );
    } on SessionExpiredException {
      _addEvent("Requests failed, log in again");
    }
  }

  Future<void> _rejectAccessToken() async {
    widget.server.rejectAccessToken();
    _addEvent("Server rejects the access token from now on");
  }

  Future<void> _revokeSession() async {
    widget.server.revokeSession();
    _addEvent("Server revoked the session");
  }

  Future<void> _logOut() async {
    await _tokenManager.clearToken();
    _addEvent("Logged out, tokens deleted");
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _isBusy = true);
    await action();
    final bool isLoggedIn = await _tokenManager.hasToken();
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _isLoggedIn = isLoggedIn;
    });
  }

  void _addEvent(String event) {
    if (mounted) setState(() => _events.add(event));
  }
}
