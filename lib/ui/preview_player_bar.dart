import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:spotify_emoodie/cubit/player_cubit.dart';
import 'spotify_embed_stub.dart'
    if (dart.library.html) 'spotify_embed_web.dart';

class PreviewPlayerBar extends StatefulWidget {
  const PreviewPlayerBar({
    super.key,
    required this.track,
    this.queue = const [],
    this.initialIndex = 0,
  });

  final Map<String, dynamic> track;
  final List<Map<String, dynamic>> queue;
  final int initialIndex;

  @override
  State<PreviewPlayerBar> createState() => _PreviewPlayerBarState();
}

class _PreviewPlayerBarState extends State<PreviewPlayerBar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final queue = widget.queue.isEmpty ? [widget.track] : widget.queue;
      context.read<PlayerCubit>().selectQueue(
        queue,
        initialIndex: widget.initialIndex,
      );
    });
  }

  String? _spotifyUrl(Map<String, dynamic> track) {
    final external = track['external_urls'] as Map<String, dynamic>?;
    final isPlaylist = track['type'] == 'playlist';
    return external?['spotify'] as String? ??
        ((track['id']?.toString().isNotEmpty ?? false)
            ? 'https://open.spotify.com/${isPlaylist ? 'playlist' : 'track'}/${track['id']}'
            : null);
  }

  Future<void> _openInSpotify(Map<String, dynamic> track) async {
    final url = _spotifyUrl(track);
    final uri = url == null ? null : Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Widget _buildWebPlayer(BuildContext context, PlayerState state) {
    final track = state.currentTrack ?? widget.track;
    final colors = Theme.of(context).colorScheme;
    final name = track['name']?.toString() ?? 'Unknown track';
    final trackId = track['id']?.toString() ?? '';
    final isPlaylist = track['type'] == 'playlist';
    final artists = isPlaylist
        ? 'Spotify playlist'
        : (track['artists'] as List<dynamic>?)
                ?.map((artist) => artist['name'].toString())
                .join(', ') ??
            'Unknown artist';

    return Material(
      color: colors.surfaceContainer,
      elevation: 12,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(artists, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                )),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _spotifyUrl(track) == null
                        ? null
                        : () => _openInSpotify(track),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('Open Spotify'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (trackId.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SpotifyEmbedView(
                    key: ValueKey('spotify-embed-$trackId'),
                    trackId: trackId,
                    playlistId: isPlaylist ? trackId : null,
                  ),
                )
              else
                const Text('Spotify did not provide a track ID for this item.'),
              const SizedBox(height: 6),
              Text(
                'Playback is provided by Spotify. Sign in there to access the listening options available to your account.',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlayerCubit, PlayerState>(
      builder: (context, state) {
        if (kIsWeb) return _buildWebPlayer(context, state);

        final track = state.currentTrack ?? widget.track;
        final colors = Theme.of(context).colorScheme;
        final name = track['name']?.toString() ?? 'Unknown track';
        final artists = (track['artists'] as List<dynamic>?)
                ?.map((artist) => artist['name'].toString())
                .join(', ') ??
            'Unknown artist';
        final album = track['album'] as Map<String, dynamic>?;
        final images = album?['images'] as List<dynamic>?;
        final artwork = images != null && images.isNotEmpty
            ? images.first['url'] as String?
            : null;
        final previewUrl = track['preview_url'] as String?;
        final hasPreview = previewUrl != null && previewUrl.isNotEmpty;
        final maxMs = state.duration.inMilliseconds > 0
            ? state.duration.inMilliseconds.toDouble()
            : 1.0;
        final currentMs = state.position.inMilliseconds
            .clamp(0, maxMs.toInt()).toDouble();
        final canPrevious = state.currentIndex > 0;
        final canNext = state.currentIndex < state.queue.length - 1;

        return Material(
          color: colors.surfaceContainer,
          elevation: 12,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: artwork == null
                            ? Container(
                                width: 46,
                                height: 46,
                                color: colors.surfaceContainerHighest,
                                child: const Icon(Icons.music_note),
                              )
                            : Image.network(
                                artwork,
                                width: 46,
                                height: 46,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 46,
                                  height: 46,
                                  color: colors.surfaceContainerHighest,
                                  child: const Icon(Icons.music_note),
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(artists, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: colors.onSurfaceVariant,
                                    )),
                            if (state.error != null)
                              Text(state.error!, style: TextStyle(color: colors.error)),
                            if (!hasPreview)
                              Text('No preview available for this track',
                                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                        color: colors.onSurfaceVariant,
                                      )),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Previous track',
                        onPressed: canPrevious && !state.loading
                            ? () => context.read<PlayerCubit>().playTrackAt(state.currentIndex - 1)
                            : null,
                        icon: const Icon(Icons.skip_previous_rounded),
                      ),
                      IconButton(
                        tooltip: hasPreview
                            ? (state.status == PlayerStatus.playing ? 'Pause preview' : 'Play preview')
                            : 'Preview unavailable',
                        onPressed: hasPreview && !state.loading
                            ? context.read<PlayerCubit>().togglePlayback
                            : null,
                        icon: state.loading
                            ? const SizedBox(
                                width: 22, height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : Icon(state.status == PlayerStatus.playing
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_fill_rounded,
                                size: 34),
                      ),
                      IconButton(
                        tooltip: 'Next track',
                        onPressed: canNext && !state.loading
                            ? () => context.read<PlayerCubit>().playTrackAt(state.currentIndex + 1)
                            : null,
                        icon: const Icon(Icons.skip_next_rounded),
                      ),
                      IconButton(
                        tooltip: 'Open in Spotify',
                        onPressed: _spotifyUrl(track) == null
                            ? null
                            : () => _openInSpotify(track),
                        icon: const Icon(Icons.open_in_new_rounded),
                      ),
                    ],
                  ),
                  if (hasPreview)
                    Slider(
                      min: 0,
                      max: maxMs,
                      value: currentMs,
                      onChanged: state.duration == Duration.zero
                          ? null
                          : (value) => context.read<PlayerCubit>().seek(
                                Duration(milliseconds: value.round()),
                              ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
