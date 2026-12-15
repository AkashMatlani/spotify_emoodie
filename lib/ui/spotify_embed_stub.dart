import 'package:flutter/material.dart';

/// Platform fallback used when the Spotify web embed is not available.
class SpotifyEmbedView extends StatelessWidget {
  const SpotifyEmbedView({super.key, required this.trackId, this.playlistId});

  final String trackId;
  final String? playlistId;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
