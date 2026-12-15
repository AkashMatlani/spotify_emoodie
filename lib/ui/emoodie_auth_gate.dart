import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:spotify_emoodie/repository/auth_repository.dart';
import 'package:spotify_emoodie/ui/search_screen.dart';

class EmoodieAuthGate extends StatefulWidget {
  const EmoodieAuthGate({super.key});

  @override
  State<EmoodieAuthGate> createState() => _EmoodieAuthGateState();
}

class _EmoodieAuthGateState extends State<EmoodieAuthGate> {
  final AuthRepository _auth = AuthRepository();
  Map<String, dynamic>? _user;
  bool _loading = true;
  String? _spotifyStatus;
  StreamSubscription<Uri>? _linkSubscription;
  static const String _apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  @override
  void initState() {
    super.initState();
    _restore();
    _listenForSpotifyReturn();
  }

  Future<void> _listenForSpotifyReturn() async {
    if (kIsWeb) {
      final status = Uri.base.queryParameters['spotify'];
      if (status != null) _handleSpotifyStatus(status);
      return;
    }
    final links = AppLinks();
    final initial = await links.getInitialLink();
    if (initial != null && initial.scheme == 'emoodie') _handleSpotifyStatus(initial.queryParameters['status'] ?? 'unavailable');
    _linkSubscription = links.uriLinkStream.listen((uri) {
      if (uri.scheme == 'emoodie' && uri.host == 'spotify-callback') {
        _handleSpotifyStatus(uri.queryParameters['status'] ?? 'unavailable');
      }
    });
  }

  void _handleSpotifyStatus(String status) {
    if (!mounted) return;
    setState(() => _spotifyStatus = status);
  }

  Future<void> _startSpotifyConnect() async {
    if (_apiBaseUrl.isEmpty) return;
    final platform = kIsWeb ? 'web' : 'android';
    final uri = Uri.parse('$_apiBaseUrl/api/spotify/login?platform=$platform');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _restore() async {
    try {
      _user = await _auth.restoreSession();
    } catch (_) {
      _user = null;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _signedIn(Map<String, dynamic> user) async {
    if (mounted) setState(() => _user = user);
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _logout() async {
    await _auth.logout();
    if (mounted) setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_user != null) return SearchScreen(userEmail: _user!['email']?.toString(), onLogout: _logout, onConnectSpotify: _startSpotifyConnect, spotifyStatus: _spotifyStatus);
    return _EmoodieAuthScreen(auth: _auth, onSignedIn: _signedIn);
  }
}

class _EmoodieAuthScreen extends StatefulWidget {
  const _EmoodieAuthScreen({required this.auth, required this.onSignedIn});
  final AuthRepository auth;
  final ValueChanged<Map<String, dynamic>> onSignedIn;

  @override
  State<_EmoodieAuthScreen> createState() => _EmoodieAuthScreenState();
}

class _EmoodieAuthScreenState extends State<_EmoodieAuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isSignup = true;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _error = null; });
    try {
      final user = _isSignup
          ? await widget.auth.register(_email.text, _password.text)
          : await widget.auth.login(_email.text, _password.text);
      widget.onSignedIn(user);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openSpotify() async {
    const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
    if (apiBaseUrl.isEmpty) {
      setState(() => _error = 'API_BASE_URL is missing. Start Emoodie with the backend URL.');
      return;
    }
    final platform = kIsWeb ? 'web' : 'android';
    final uri = Uri.parse('$apiBaseUrl/api/spotify/login?platform=$platform');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              color: colors.surfaceContainer,
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.graphic_eq_rounded, color: Color(0xFF1ED760), size: 58),
                      const SizedBox(height: 14),
                      Text(_isSignup ? 'Create your Emoodie account' : 'Welcome back',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text('Sign in to access your Emoodie music discovery experience.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
                      const SizedBox(height: 24),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(labelText: 'Email address', prefixIcon: Icon(Icons.email_outlined)),
                        validator: (value) => value == null || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())
                          ? 'Enter a valid email address.' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        autofillHints: _isSignup ? const [AutofillHints.newPassword] : const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscure = !_obscure),
                            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                        validator: (value) => value == null || value.length < 8
                          ? 'Use at least 8 characters.' : null,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(_error!, style: TextStyle(color: colors.error)),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
                        child: _busy
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(_isSignup ? 'Create account' : 'Log in'),
                      ),
                      TextButton(
                        onPressed: _busy ? null : () => setState(() { _isSignup = !_isSignup; _error = null; }),
                        child: Text(_isSignup ? 'Already have an account? Log in' : 'New to Emoodie? Create an account'),
                      ),
                      const Divider(height: 28),
                      OutlinedButton.icon(
                        onPressed: _openSpotify,
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('Connect Spotify'),
                      ),
                      const SizedBox(height: 8),
                      Text('You will be sent to Spotify to sign in and approve access, then returned to Emoodie.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
