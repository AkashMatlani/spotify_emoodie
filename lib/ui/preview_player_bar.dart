import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Compact preview player. Spotify preview URLs are optional and may be absent.
class PreviewPlayerBar extends StatefulWidget {
  const PreviewPlayerBar({super.key, required this.track});

  final Map<String, dynamic> track;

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

  String? get _previewUrl => widget.track['preview_url'] as String?;

  String? get _spotifyUrl {
    final external = widget.track['external_urls'] as Map<String, dynamic>?;
    return external?['spotify'] as String?;
  }

  @override
  void initState() {
    super.initState();
    _player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playerState = state);
    });
    _player.onPositionChanged.listen((position) {
      if (mounted) setState(() => _position = position);
    });
    _player.onDurationChanged.listen((duration) {
      if (mounted) setState(() => _duration = duration);
    });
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

  Future<void> _openInSpotify() async {
    final url = _spotifyUrl;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final name = widget.track['name']?.toString() ?? 'Unknown track';
    final artists = (widget.track['artists'] as List<dynamic>?)
            ?.map((artist) => artist['name'].toString())
            .join(', ') ??
        'Unknown artist';
    final album = widget.track['album'] as Map<String, dynamic>?;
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
