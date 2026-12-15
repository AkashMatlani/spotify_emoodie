import 'dart:collection';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

/// Hosts Spotify's official web Embed in a Flutter Web platform view.
class SpotifyEmbedView extends StatefulWidget {
  const SpotifyEmbedView({super.key, required this.trackId, this.playlistId});

  final String trackId;
  final String? playlistId;
  bool get isPlaylist => playlistId != null && playlistId!.isNotEmpty;

  @override
  State<SpotifyEmbedView> createState() => _SpotifyEmbedViewState();
}

class _SpotifyEmbedViewState extends State<SpotifyEmbedView> {
  static int _nextViewId = 0;
  static final Set<String> _registeredViewTypes = HashSet<String>();

  late final String _viewType;

  @override
  void initState() {
    super.initState();
    _viewType = 'spotify-embed-${_nextViewId++}';
    _registerView();
  }

  void _registerView() {
    if (!_registeredViewTypes.add(_viewType)) return;

    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final iframe = html.IFrameElement()
        ..src = 'https://open.spotify.com/embed/${widget.isPlaylist ? 'playlist' : 'track'}/${Uri.encodeComponent(widget.playlistId ?? widget.trackId)}?utm_source=generator&theme=0'
        ..title = 'Spotify player'
        ..allow = 'autoplay; clipboard-write; encrypted-media; fullscreen; picture-in-picture'
        ..allowFullscreen = true
        ..setAttribute('loading', 'lazy')
        ..width = '100%'
        ..height = widget.isPlaylist ? '352' : '152'
        ..style.border = '0'
        ..style.borderRadius = '12px';
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: widget.isPlaylist ? 352 : 152,
      child: HtmlElementView(viewType: _viewType),
    );
  }
}
