import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'dart:html' as html;

import 'search_screen.dart';

const _clientId = String.fromEnvironment('SPOTIFY_CLIENT_ID');
const _redirectUri = 'http://127.0.0.1:7357/';
const _verifierKey = 'emoodie_spotify_pkce_verifier';
const _stateKey = 'emoodie_spotify_oauth_state';
const _profileKey = 'emoodie_spotify_profile';

class SpotifyAuthGate extends StatefulWidget {
  const SpotifyAuthGate({super.key});

  @override
  State<SpotifyAuthGate> createState() => _SpotifyAuthGateState();
}

class _SpotifyAuthGateState extends State<SpotifyAuthGate> {
  final Dio _dio = Dio();
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final query = Uri.parse(html.window.location.href).queryParameters;
    if (query['error'] != null) {
      _finishCallbackUrl();
      setState(() {
        _error = 'Spotify sign-in was cancelled or denied: ${query['error']}';
        _loading = false;
      });
      return;
    }

    final code = query['code'];
    if (code != null) {
      await _completeSignIn(code, query['state']);
      return;
    }

    final cached = html.window.sessionStorage[_profileKey];
    if (cached != null) {
      try {
        _profile = Map<String, dynamic>.from(jsonDecode(cached) as Map);
      } catch (_) {
        html.window.sessionStorage.remove(_profileKey);
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _completeSignIn(String code, String? returnedState) async {
    try {
      final expectedState = html.window.sessionStorage[_stateKey];
      final verifier = html.window.sessionStorage[_verifierKey];
      if (expectedState == null ||
          returnedState == null ||
          returnedState != expectedState ||
          verifier == null) {
        throw Exception('The sign-in verification failed. Please try again.');
      }

      final tokenResponse = await _dio.post<Map<String, dynamic>>(
        'https://accounts.spotify.com/api/token',
        data: {
          'client_id': _clientId,
          'grant_type': 'authorization_code',
          'code': code,
          'redirect_uri': _redirectUri,
          'code_verifier': verifier,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      final accessToken = tokenResponse.data?['access_token'] as String?;
      if (accessToken == null) throw Exception('Spotify did not return an access token.');

      final profileResponse = await _dio.get<Map<String, dynamic>>(
        'https://api.spotify.com/v1/me',
        options: Options(headers: {'Authorization': 'Bearer $accessToken'}),
      );
      final profile = profileResponse.data ?? <String, dynamic>{};
      html.window.sessionStorage[_profileKey] = jsonEncode(profile);
      _profile = profile;
      _finishCallbackUrl();
    } catch (error) {
      _finishCallbackUrl();
      _error = error is DioException
          ? 'Could not complete Spotify sign-in. Check your app settings and try again.'
          : error.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => _loading = false);
  }

  void _finishCallbackUrl() {
    html.window.sessionStorage.remove(_verifierKey);
    html.window.sessionStorage.remove(_stateKey);
    html.window.history.replaceState(null, '', _redirectUri);
  }

  String _randomValue(int length) {
    final random = Random.secure();
    final bytes = List<int>.generate(length, (_) => random.nextInt(256));
    return base64UrlEncode(bytes).replaceAll('=', '');
  }

  Future<void> _signIn() async {
    if (_clientId.isEmpty) {
      setState(() => _error = 'Spotify Client ID is missing. Run Flutter with --dart-define=SPOTIFY_CLIENT_ID=YOUR_CLIENT_ID.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    final verifier = _randomValue(64);
    final state = _randomValue(24);
    final challenge = base64UrlEncode(sha256.convert(utf8.encode(verifier)).bytes)
        .replaceAll('=', '');
    html.window.sessionStorage[_verifierKey] = verifier;
    html.window.sessionStorage[_stateKey] = state;

    final authorizeUri = Uri.https('accounts.spotify.com', '/authorize', {
      'client_id': _clientId,
      'response_type': 'code',
      'redirect_uri': _redirectUri,
      'code_challenge_method': 'S256',
      'code_challenge': challenge,
      'state': state,
      'scope': 'user-read-private user-read-email',
    });
    html.window.location.assign(authorizeUri.toString());
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (profile != null) {
      return SearchScreen(
        // The profile is shown in the welcome panel on the authenticated entry.
      );
    }

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.graphic_eq_rounded, color: Color(0xFF1ED760), size: 64),
                const SizedBox(height: 18),
                Text('Welcome to Emoodie',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text(
                  'Connect your Spotify account to get started. Spotify securely handles your sign-in.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 26),
                if (_error != null) ...[
                  Text(_error!, textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  const SizedBox(height: 14),
                ],
                FilledButton.icon(
                  onPressed: _signIn,
                  icon: const Icon(Icons.login_rounded),
                  label: const Text('Continue with Spotify'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF1ED760),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'We request basic profile and email access only. Your Spotify password is never shared with Emoodie.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
