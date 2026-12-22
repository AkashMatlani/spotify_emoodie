import 'dart:collection';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

/// Hosts Spotify's official web Embed in a Flutter Web platform view.
class SpotifyEmbedView extends StatefulWidget {
  const SpotifyEmbedView({
    super.key,
    required this.trackId,
    this.playlistId,
    this.contentType,
  });

  final String trackId;
  final String? playlistId;
  final String? contentType;

  String get resolvedType => contentType ??
      ((playlistId != null && playlistId!.isNotEmpty) ? 'playlist' : 'track');

  String get resolvedId => playlistId ?? trackId;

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
        ..src = 'https://open.spotify.com/embed/${widget.resolvedType}/${Uri.encodeComponent(widget.resolvedId)}?utm_source=generator&theme=0'
        ..title = 'Spotify ${widget.resolvedType} player'
        ..allow = 'autoplay; clipboard-write; encrypted-media; fullscreen; picture-in-picture'
        ..allowFullscreen = true
        ..setAttribute('loading', 'lazy')
        ..width = '100%'
        ..height = widget.resolvedType == 'playlist' || widget.resolvedType == 'album' ? '180' : '152'
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.display = 'block'
        ..style.border = '0'
        ..style.borderRadius = '12px';
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.resolvedType == 'playlist' || widget.resolvedType == 'album' ? 180.0 : 152.0;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: HtmlElementView(viewType: _viewType),
    );
  }
}
