import 'dart:collection';
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';

/// Hosts Spotify's official web Embed in a Flutter Web platform view.
class SpotifyEmbedView extends StatefulWidget {
  const SpotifyEmbedView({super.key, required this.trackId});

  final String trackId;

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
        ..src = 'https://open.spotify.com/embed/track/${Uri.encodeComponent(widget.trackId)}?utm_source=generator&theme=0'
        ..title = 'Spotify player'
        ..allow = 'autoplay; clipboard-write; encrypted-media; fullscreen; picture-in-picture'
        ..allowFullscreen = true
        ..setAttribute('loading', 'lazy')
        ..width = '100%'
        ..height = '152'
        ..style.border = '0'
        ..style.borderRadius = '12px';
      return iframe;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 152,
      child: HtmlElementView(viewType: _viewType),
    );
  }
}
