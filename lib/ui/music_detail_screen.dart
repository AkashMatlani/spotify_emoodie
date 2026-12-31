import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spotify_emoodie/cubit/player_cubit.dart';
import 'package:spotify_emoodie/repository/spotify_repository.dart';
import 'package:spotify_emoodie/ui/preview_player_bar.dart';

class MusicDetailScreen extends StatefulWidget {
  const MusicDetailScreen({super.key, required this.item, required this.type});

  final Map<String, dynamic> item;
  final String type;

  @override
  State<MusicDetailScreen> createState() => _MusicDetailScreenState();
}

class _MusicDetailScreenState extends State<MusicDetailScreen> {
  final SpotifyRepository _repository = SpotifyRepository();
  late Future<Map<String, dynamic>> _details;

  @override
  void initState() {
    super.initState();
    _details = _loadDetails();
  }

  Future<Map<String, dynamic>> _loadDetails() async {
    final id = widget.item['id']?.toString();
    if (id == null || id.isEmpty) throw Exception('Spotify did not provide an item ID.');
    final response = widget.type == 'album'
        ? await _repository.getAlbumTracks(id)
        : await _repository.getArtist(id);
    return Map<String, dynamic>.from(response.data as Map);
  }

  String _artistNames(dynamic artists) {
    if (artists is! List || artists.isEmpty) return '';
    return artists.map((artist) => artist['name']?.toString() ?? '').where((name) => name.isNotEmpty).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final isAlbum = widget.type == 'album';
    final images = item['images'] as List<dynamic>?;
    final artwork = images != null && images.isNotEmpty ? images.first['url']?.toString() : null;
    final title = item['name']?.toString() ?? (isAlbum ? 'Album' : 'Artist');

    return Scaffold(
      bottomNavigationBar: BlocBuilder<PlayerCubit, PlayerState>(
        builder: (context, playerState) {
          final track = playerState.currentTrack;
          if (track == null) return const SizedBox.shrink();
          return PreviewPlayerBar(
            key: ValueKey(track['id'] ?? track['name']),
            track: track,
            queue: playerState.queue,
            initialIndex: playerState.currentIndex,
          );
        },
      ),
      appBar: AppBar(title: Text(isAlbum ? 'Album' : 'Artist')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _details,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 48),
                    const SizedBox(height: 12),
                    const Text('Could not load details. Please try again.'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () {
                        setState(() {
                          _details = _loadDetails();
                        });
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final data = snapshot.data ?? {};
          final artistData = isAlbum ? null : (data['artist'] as Map<String, dynamic>?);
          final displayItem = artistData ?? item;
          final displayImages = displayItem['images'] as List<dynamic>?;
          final displayArtwork = displayImages != null && displayImages.isNotEmpty
              ? displayImages.first['url']?.toString()
              : artwork;
          final displayTitle = displayItem['name']?.toString() ?? title;

          if (isAlbum) {
            final tracks = (data['items'] as List<dynamic>?) ?? [];
            return _buildAlbumContent(context, displayTitle, displayArtwork, tracks);
          }
          final albums = (data['albums'] as List<dynamic>?) ?? [];
          return _buildArtistContent(context, displayTitle, displayArtwork, displayItem, albums);
        },
      ),
    );
  }

  Widget _hero(String title, String? artwork, String subtitle, {bool circular = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(circular ? 120 : 14),
            child: artwork == null
                ? Container(
                    width: 210,
                    height: 210,
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: const Icon(Icons.music_note, size: 64),
                  )
                : Image.network(
                    artwork,
                    width: 210,
                    height: 210,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 210,
                      height: 210,
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.music_note, size: 64),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 22),
        Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }

  Widget _buildAlbumContent(BuildContext context, String title, String? artwork, List<dynamic> tracks) {
    final artists = _artistNames(widget.item['artists']);
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
      children: [
        _hero(title, artwork, artists.isEmpty ? 'Album' : artists),
        const SizedBox(height: 26),
        Text('Tracks', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        if (tracks.isEmpty) const Text('No tracks were returned for this album.'),
        ...tracks.asMap().entries.map((entry) {
          final track = Map<String, dynamic>.from(entry.value as Map);
          final duration = track['duration_ms'] as int? ?? 0;
          final time = '${duration ~/ 60000}:${((duration % 60000) ~/ 1000).toString().padLeft(2, '0')}';
          return ListTile(
            leading: Text('${entry.key + 1}', style: Theme.of(context).textTheme.bodySmall),
            title: Text(track['name']?.toString() ?? 'Unknown track', maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(_artistNames(track['artists'])),
            trailing: Text(time),
            onTap: () => context.read<PlayerCubit>().selectQueue(
              tracks.map((value) => Map<String, dynamic>.from(value as Map)).toList(),
              initialIndex: entry.key,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildArtistContent(BuildContext context, String title, String? artwork, Map<String, dynamic> artist, List<dynamic> albums) {
    final genres = (artist['genres'] as List<dynamic>?)?.join(' · ') ?? '';
    final followers = artist['followers'] is Map ? artist['followers']['total'] : null;
    final subtitle = [
      if (followers is num) '${followers.toString()} followers',
      if (genres.isNotEmpty) genres,
    ].join(' · ');
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 32),
      children: [
        _hero(title, artwork, subtitle.isEmpty ? 'Artist profile' : subtitle, circular: true),
        const SizedBox(height: 28),
        Text('Albums and singles', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        if (albums.isEmpty) const Text('No albums were returned for this artist.'),
        ...albums.map((raw) {
          final album = Map<String, dynamic>.from(raw as Map);
          final albumImages = album['images'] as List<dynamic>?;
          final image = albumImages != null && albumImages.isNotEmpty ? albumImages.first['url']?.toString() : null;
          return Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: ListTile(
              leading: image == null
                  ? const Icon(Icons.album)
                  : Image.network(image, width: 52, height: 52, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(Icons.album)),
              title: Text(album['name']?.toString() ?? 'Album'),
              subtitle: Text('${album['album_type'] ?? 'Album'} · ${album['release_date'] ?? ''}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => MusicDetailScreen(item: album, type: 'album'),
              )),
            ),
          );
        }),
      ],
    );
  }
}
