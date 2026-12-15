import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'spotify_embed_stub.dart'
    if (dart.library.html) 'spotify_embed_web.dart';

/// Compact preview player. Spotify preview URLs are optional and may be absent.
class PreviewPlayerBar extends StatefulWidget {
  const PreviewPlayerBar({super.key, required this.track, this.queue = const [] , this.initialIndex = 0});

  final Map<String, dynamic> track;
  final List<Map<String, dynamic>> queue;
  final int initialIndex;

  @override
  State<PreviewPlayerBar> createState() => _PreviewPlayerBarState();
}

class _PreviewPlayerBarState extends State<PreviewPlayerBar> {
  final AudioPlayer _player = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  bool _loading = false;
  String? _error;
  late List<Map<String, dynamic>> _queue;
  late int _currentIndex;

  Map<String, dynamic> get _currentTrack => _queue.isNotEmpty ? _queue[_currentIndex] : widget.track;
  String? get _previewUrl => _currentTrack['preview_url'] as String?;

  String? get _spotifyUrl {
    final external = _currentTrack['external_urls'] as Map<String, dynamic>?;
    final isPlaylist = _currentTrack['type'] == 'playlist';
    return external?['spotify'] as String? ??
        ((_currentTrack['id']?.toString().isNotEmpty ?? false)
            ? 'https://open.spotify.com/${isPlaylist ? 'playlist' : 'track'}/${_currentTrack['id']}'
            : null);
  }

  @override
  void initState() {
    super.initState();
    _queue = widget.queue.isEmpty ? [widget.track] : widget.queue;
    _currentIndex = widget.initialIndex.clamp(0, _queue.length - 1).toInt();
    _player.onPlayerComplete.listen((_) {
      if (_currentIndex < _queue.length - 1) _playTrackAt(_currentIndex + 1);
    });
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playerState = state);
    });
    _player.onPositionChanged.listen((position) {
      if (mounted) setState(() => _position = position);
    });
    _player.onDurationChanged.listen((duration) {
      if (mounted) setState(() => _duration = duration);
    });

    // Start a preview as soon as the user selects a track. Tracks without a
    // Spotify preview remain selectable and can still be opened in Spotify.
    if (_previewUrl != null && _previewUrl!.isNotEmpty) {
      _playTrackAt(_currentIndex);
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlayback() async {
    if (_previewUrl == null || _previewUrl!.isEmpty) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_playerState == PlayerState.playing) {
        await _player.pause();
      } else if (_playerState == PlayerState.paused) {
        await _player.resume();
      } else {
        await _player.play(UrlSource(_previewUrl!));
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Preview could not be played.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _playTrackAt(int index) async {
    if (index < 0 || index >= _queue.length) return;
    setState(() {
      _currentIndex = index;
      _position = Duration.zero;
      _duration = Duration.zero;
      _error = null;
      _loading = true;
    });
    try {
      await _player.stop();
      final url = _previewUrl;
      if (url != null && url.isNotEmpty) await _player.play(UrlSource(url));
    } catch (_) {
      if (mounted) setState(() => _error = 'Preview could not be played.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openInSpotify() async {
    final url = _spotifyUrl;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _buildWebPlayer(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = _currentTrack['name']?.toString() ?? 'Unknown track';
    final trackId = _currentTrack['id']?.toString() ?? '';
    final isPlaylist = _currentTrack['type'] == 'playlist';
    final artists = isPlaylist
        ? 'Spotify playlist'
        : (_currentTrack['artists'] as List<dynamic>?)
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
                    onPressed: _spotifyUrl == null ? null : _openInSpotify,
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
    if (kIsWeb) return _buildWebPlayer(context);

    final colors = Theme.of(context).colorScheme;
    final name = _currentTrack['name']?.toString() ?? 'Unknown track';
    final artists = (_currentTrack['artists'] as List<dynamic>?)
            ?.map((artist) => artist['name'].toString())
            .join(', ') ??
        'Unknown artist';
    final album = _currentTrack['album'] as Map<String, dynamic>?;
    final images = album?['images'] as List<dynamic>?;
    final artwork = images != null && images.isNotEmpty
        ? images.first['url'] as String?
        : null;
    final hasPreview = _previewUrl != null && _previewUrl!.isNotEmpty;
    final maxMs = _duration.inMilliseconds > 0
        ? _duration.inMilliseconds.toDouble()
        : 1.0;
    final currentMs = _position.inMilliseconds.clamp(0, maxMs.toInt()).toDouble();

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
                        if (_error != null)
                          Text(_error!, style: TextStyle(color: colors.error)),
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
                    onPressed: _currentIndex > 0 && !_loading ? () => _playTrackAt(_currentIndex - 1) : null,
                    icon: const Icon(Icons.skip_previous_rounded),
                  ),
                  IconButton(
                    tooltip: hasPreview
                        ? (_playerState == PlayerState.playing ? 'Pause preview' : 'Play preview')
                        : 'Preview unavailable',
                    onPressed: hasPreview && !_loading ? _togglePlayback : null,
                    icon: _loading
                        ? const SizedBox(
                            width: 22, height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(_playerState == PlayerState.playing
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded,
                            size: 34),
                  ),
                  IconButton(
                    tooltip: 'Next track',
                    onPressed: _currentIndex < _queue.length - 1 && !_loading
                        ? () => _playTrackAt(_currentIndex + 1)
                        : null,
                    icon: const Icon(Icons.skip_next_rounded),
                  ),
                  IconButton(
                    tooltip: 'Open in Spotify',
                    onPressed: _spotifyUrl == null ? null : _openInSpotify,
                    icon: const Icon(Icons.open_in_new_rounded),
                  ),
                ],
              ),
              if (hasPreview)
                Slider(
                  min: 0,
                  max: maxMs,
                  value: currentMs,
                  onChanged: _duration == Duration.zero
                      ? null
                      : (value) => _player.seek(Duration(milliseconds: value.round())),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
