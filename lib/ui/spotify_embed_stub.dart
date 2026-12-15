import 'package:flutter/material.dart';

/// Platform fallback used when the Spotify web embed is not available.
class SpotifyEmbedView extends StatelessWidget {
  const SpotifyEmbedView({super.key, required this.trackId});

  final String trackId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
