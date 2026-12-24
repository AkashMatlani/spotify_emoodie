import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spotify_emoodie/bloc/search_bloc.dart';
import 'package:spotify_emoodie/bloc/search_events.dart';
import 'package:spotify_emoodie/bloc/search_state.dart';
import 'package:spotify_emoodie/cubit/search_type_cubit.dart';
import 'package:spotify_emoodie/ui/preview_player_bar.dart';
import 'package:spotify_emoodie/ui/music_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.spotifyProfile, this.userEmail, this.onLogout, this.onConnectSpotify, this.spotifyStatus});

  final Map<String, dynamic>? spotifyProfile;
  final String? userEmail;
  final VoidCallback? onLogout;
  final VoidCallback? onConnectSpotify;
  final String? spotifyStatus;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  Map<String, dynamic>? _selectedTrack;
  List<Map<String, dynamic>> _playQueue = [];
  int _selectedTrackIndex = 0;
  bool _showDiscover = false;

  @override
  void initState() {
    super.initState();
    if (widget.spotifyStatus == 'unavailable' || widget.spotifyStatus == 'cancelled') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.spotifyStatus == 'cancelled' ? 'Spotify sign-in was cancelled.' : 'Spotify could not complete sign-in. You can still use Emoodie mood playlists.')));
      });
    }
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spotifyStatus != widget.spotifyStatus &&
        (widget.spotifyStatus == 'unavailable' || widget.spotifyStatus == 'cancelled')) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.spotifyStatus == 'cancelled'
                ? 'Spotify sign-in was cancelled.'
                : 'Spotify could not complete sign-in. You can still explore Emoodie.'),
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      bottomNavigationBar: _selectedTrack == null
          ? null
          : PreviewPlayerBar(
              key: ValueKey(_selectedTrack!['id'] ?? _selectedTrack!['name']),
              track: _selectedTrack!,
              queue: _playQueue,
              initialIndex: _selectedTrackIndex,
            ),
      appBar: AppBar(
        titleSpacing: 24,
        title: Row(
          children: [
            Icon(Icons.graphic_eq_rounded, color: colors.primary, size: 29),
            const SizedBox(width: 10),
            const Text('Emoodie', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          if (widget.userEmail != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width < 480 ? 96 : 160,
                  ),
                  child: Text('HI, ${widget.userEmail}', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(color: colors.primary, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          if (widget.spotifyProfile?['display_name'] != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: Text(
                  'HI, ${widget.spotifyProfile!['display_name']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (widget.onConnectSpotify != null)
            TextButton.icon(
              onPressed: widget.spotifyStatus == 'connected' ? null : widget.onConnectSpotify,
              icon: Icon(widget.spotifyStatus == 'connected'
                  ? Icons.check_circle_rounded
                  : Icons.link_rounded),
              label: Text(widget.spotifyStatus == 'connected'
                  ? 'Spotify connected'
                  : 'Connect Spotify'),
            ),
          if (widget.onLogout != null)
            IconButton(
              tooltip: 'Log out',
              onPressed: widget.onLogout,
              icon: const Icon(Icons.logout_rounded),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: MediaQuery.sizeOf(context).width < 480
                ? IconButton(
                    tooltip: _showDiscover ? 'Back to search' : 'Discover music',
                    onPressed: () => setState(() => _showDiscover = !_showDiscover),
                    icon: Icon(_showDiscover ? Icons.arrow_back_rounded : Icons.explore_outlined),
                  )
                : TextButton.icon(
                    onPressed: () => setState(() => _showDiscover = !_showDiscover),
                    icon: Icon(_showDiscover ? Icons.arrow_back_rounded : Icons.explore_outlined),
                    label: Text(_showDiscover ? 'BACK TO SEARCH' : 'DISCOVER MUSIC'),
                  ),
          ),
        ],
      ),
      body: _showDiscover ? const _DiscoverMusicContent() : Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                    const SizedBox(height: 16),
                    Text(
                      'Find your next favourite.',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Search music or choose a mood to start listening.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('PLAY BY MOOD', style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant, letterSpacing: 1.3, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 42,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _MoodChip(label: '😊 Happy', onPressed: () => _playMoodPlaylist('Mood Booster', '37i9dQZF1DX3rxVfibe1L0')),
                          _MoodChip(label: '💙 Sad', onPressed: () => _playMoodPlaylist('Life Sucks', '37i9dQZF1DX3YSRoSdA634')),
                          _MoodChip(label: '🌙 Chill', onPressed: () => _playMoodPlaylist('Chill Hits', '37i9dQZF1DX4WYpdgoIcn6')),
                          _MoodChip(label: '🎯 Focus', onPressed: () => _playMoodPlaylist('Deep Focus', '37i9dQZF1DWZeKCadgRdKQ')),
                          _MoodChip(label: '🔥 Workout', onPressed: () => _playMoodPlaylist('Beast Mode', '37i9dQZF1DX76Wlfdnj7AP')),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _controller,
                      onChanged: (query) => _onSearchChanged(context, query),
                      onSubmitted: (query) => _submitSearch(context, query),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'What do you want to listen to?',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _controller.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _debounce?.cancel();
                                  _controller.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                        filled: true,
                        fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.55),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.45)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(color: colors.primary, width: 1.6),
                        ),
                        contentPadding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                    const SizedBox(height: 12),
                    BlocBuilder<SearchTypeCubit, String>(
                      builder: (context, selectedType) {
                        return SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'album',
                              label: Text('Albums'),
                              icon: Icon(Icons.album_outlined),
                            ),
                            ButtonSegment(
                              value: 'artist',
                              label: Text('Artists'),
                              icon: Icon(Icons.person_outline_rounded),
                            ),
                            ButtonSegment(
                              value: 'track',
                              label: Text('Tracks'),
                              icon: Icon(Icons.music_note_rounded),
                            ),
                          ],
                          selected: {selectedType},
                          showSelectedIcon: false,
                          onSelectionChanged: (selection) {
                            final type = selection.first;
                            if (type == 'album') {
                              context.read<SearchTypeCubit>().selectAlbum();
                            } else if (type == 'artist') {
                              context.read<SearchTypeCubit>().selectArtist();
                            } else {
                              context.read<SearchTypeCubit>().selectTrack();
                            }
                            if (_controller.text.trim().isNotEmpty) {
                              context.read<SearchBloc>().add(
                                FetchSearchResults(_controller.text.trim(), type),
                              );
                            }
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: BlocBuilder<SearchBloc, SearchState>(
                        builder: (context, state) {
                          if (state is SearchLoading) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          if (state is SearchLoaded) {
                            if (state.results.isEmpty) {
                              return const _MessageState(
                                icon: Icons.search_off_rounded,
                                title: 'No results found',
                                message: 'Try another track, artist or album name.',
                              );
                            }
                            if (state.type == 'album') {
                              return _AlbumResults(
                                results: state.results,
                                onAlbumSelected: (album) => _openDetails(context, album, 'album'),
                              );
                            }
                            if (state.type == 'artist') {
                              return _ArtistResults(
                                results: state.results,
                                onArtistSelected: (artist) => _openDetails(context, artist, 'artist'),
                              );
                            }
                            return _TrackResults(
                              results: state.results,
                              onTrackSelected: (track) {
                                final queue = state.results
                                    .map((result) => Map<String, dynamic>.from(result as Map))
                                    .toList();
                                final index = queue.indexWhere((item) => item['id'] == track['id']);
                                setState(() {
                                  _playQueue = queue;
                                  _selectedTrackIndex = index < 0 ? 0 : index;
                                  _selectedTrack = track;
                                });
                              },
                            );
                          }
                          if (state is SearchError) {
                            return _SearchErrorPanel(
                              state: state,
                              onRetry: state.retryable && _controller.text.trim().isNotEmpty
                                  ? () => _submitSearch(context, _controller.text)
                                  : null,
                            );
                          }
                          return const _MessageState(
                            icon: Icons.headphones_rounded,
                            title: 'Your music journey starts here',
                            message: 'Search for a track, album or artist to get started.',
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }

  void _playMoodPlaylist(String name, String playlistId) {
    setState(() {
      _selectedTrack = {
        'id': playlistId,
        'type': 'playlist',
        'name': name,
        'artists': <Map<String, dynamic>>[],
        'external_urls': {'spotify': 'https://open.spotify.com/playlist/$playlistId'},
      };
      _playQueue = [_selectedTrack!];
      _selectedTrackIndex = 0;
    });
  }

  void _openDetails(BuildContext context, Map<String, dynamic> item, String type) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => MusicDetailScreen(item: item, type: type),
    ));
  }

  void _onSearchChanged(BuildContext context, String query) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      _submitSearch(context, query);
    });
  }

  void _submitSearch(BuildContext context, String query) {
    final value = query.trim();
    if (value.isEmpty) return;
    final selectedType = context.read<SearchTypeCubit>().state;
    context.read<SearchBloc>().add(FetchSearchResults(value, selectedType));
  }
}

class _AlbumResults extends StatelessWidget {
  const _AlbumResults({required this.results, required this.onAlbumSelected});

  final List<dynamic> results;
  final ValueChanged<Map<String, dynamic>> onAlbumSelected;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1000 ? 5 : width >= 760 ? 4 : width >= 520 ? 3 : 2;

    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 28),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: width < 520 ? 0.72 : 0.78,
      ),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final item = results[index] as Map<String, dynamic>;
        final images = item['images'] as List<dynamic>?;
        final artists = item['artists'] as List<dynamic>?;
        final imageUrl = images != null && images.isNotEmpty
            ? images.first['url'] as String?
            : null;

        return Card(
          clipBehavior: Clip.antiAlias,
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: InkWell(
            onTap: () => onAlbumSelected(item),
            child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SizedBox(
                    width: double.infinity,
                    child: imageUrl == null
                        ? const _ArtworkPlaceholder()
                        : Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const _ArtworkPlaceholder(),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  item['name']?.toString() ?? 'Unknown album',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  artists != null && artists.isNotEmpty
                      ? artists.first['name']?.toString() ?? 'Unknown artist'
                      : 'Album',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (item['release_date'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      (item['album_type'] ?? 'Album').toString() + ' · ' +
                          item['release_date'].toString().split('-').first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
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

class _ArtistResults extends StatelessWidget {
  const _ArtistResults({required this.results, required this.onArtistSelected});

  final List<dynamic> results;
  final ValueChanged<Map<String, dynamic>> onArtistSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = results[index] as Map<String, dynamic>;
        final images = item['images'] as List<dynamic>?;
        final imageUrl = images != null && images.isNotEmpty
            ? images.first['url'] as String?
            : null;

        return Card(
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: ListTile(
            onTap: () => onArtistSelected(item),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: CircleAvatar(
              radius: 28,
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              backgroundImage: imageUrl == null ? null : NetworkImage(imageUrl),
              child: imageUrl == null ? const Icon(Icons.person_rounded) : null,
            ),
            title: Text(
              item['name']?.toString() ?? 'Unknown artist',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: const Text('Artist'),
            trailing: Icon(Icons.chevron_right_rounded,
                color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
        );
      },
    );
  }
}

class _TrackResults extends StatelessWidget {
  const _TrackResults({required this.results, required this.onTrackSelected});

  final List<dynamic> results;
  final ValueChanged<Map<String, dynamic>> onTrackSelected;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 28),
      itemCount: results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = results[index] as Map<String, dynamic>;
        final album = item['album'] as Map<String, dynamic>?;
        final images = album?['images'] as List<dynamic>?;
        final imageUrl = images != null && images.isNotEmpty
            ? images.first['url'] as String?
            : null;
        final artists = (item['artists'] as List<dynamic>?)
                ?.map((artist) => artist['name'].toString())
                .join(', ') ??
            'Unknown artist';
        final durationMs = item['duration_ms'] as int? ?? 0;
        final minutes = durationMs ~/ 60000;
        final seconds = ((durationMs % 60000) ~/ 1000).toString().padLeft(2, '0');

        return Card(
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: ListTile(
            onTap: () => onTrackSelected(item),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: SizedBox(
                width: 52,
                height: 52,
                child: imageUrl == null
                    ? const _ArtworkPlaceholder()
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const _ArtworkPlaceholder(),
                      ),
              ),
            ),
            title: Text(
              item['name']?.toString() ?? 'Unknown track',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              artists + ' · ' + (album?['name']?.toString() ?? 'Single'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Text(
              '$minutes:$seconds',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        );
      },
    );
  }
}

class _DiscoverMusicContent extends StatelessWidget {
  const _DiscoverMusicContent();

  static const _playlists = [
    ('😊', 'Happy Mood Booster', 'Feel-good favourites', '37i9dQZF1DX3rxVfibe1L0', Color(0xFFB8E994)),
    ('💙', 'Sad Life Sucks', 'For the emotional days', '37i9dQZF1DX3YSRoSdA634', Color(0xFF82CCDD)),
    ('🌙', 'Chill Hits', 'Slow down and unwind', '37i9dQZF1DX4WYpdgoIcn6', Color(0xFF786FA6)),
    ('🎯', 'Deep Focus', 'Music to help you concentrate', '37i9dQZF1DWZeKCadgRdKQ', Color(0xFFF5CD79)),
    ('🔥', 'Beast Mode', 'Bring the energy', '37i9dQZF1DX76Wlfdnj7AP', Color(0xFFE77F67)),
  ];

  static const _featured = [
    ('track', 'Blinding Lights', 'The Weeknd', '0VjIjW4GlUZAMYd2vXMi3b'),
    ('album', 'After Hours', 'The Weeknd', '4yP0hdKOZPNshxUOjY0cZj'),
    ('artist', 'The Weeknd', 'Artist profile', '1Xyo4u8uXC1ZmMpatF05PJ'),
  ];

  Future<void> _openSpotify(BuildContext context, String type, String id) async {
    final uri = Uri.parse('https://open.spotify.com/$type/$id');
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Could not open Spotify. Please check your browser or app settings.'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: () => _openSpotify(context, type, id),
            ),
          ),
        );
      }
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Spotify could not be opened. Please try again.'),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () => _openSpotify(context, type, id),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          children: [
            Text('DISCOVER MUSIC', style: theme.textTheme.labelMedium?.copyWith(
              color: colors.primary, letterSpacing: 1.5, fontWeight: FontWeight.w800,
            )),
            const SizedBox(height: 10),
            Text('Find the sound for your moment.', style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800, letterSpacing: -0.7,
            )),
            const SizedBox(height: 8),
            Text('Explore playlists for every mood, plus a few featured picks selected for you.',
              style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant)),
            const SizedBox(height: 28),
            Text('PLAYLISTS FOR EVERY MOOD', style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant, letterSpacing: 1.2, fontWeight: FontWeight.w800,
            )),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, constraints) {
              final columns = constraints.maxWidth >= 760 ? 3 : constraints.maxWidth >= 480 ? 2 : 1;
              final cardWidth = (constraints.maxWidth - (14 * (columns - 1))) / columns;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: _playlists.map((item) => SizedBox(
                  width: cardWidth,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 116),
                    child: Material(
                      color: item.$5.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => _openSpotify(context, 'playlist', item.$4),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                            Text(item.$1, style: const TextStyle(fontSize: 34)),
                            const SizedBox(width: 14),
                            Expanded(child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.$2, softWrap: true,
                                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                                const SizedBox(height: 5),
                                Text(item.$3, softWrap: true,
                                  style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                              ],
                            )),
                            const SizedBox(width: 4),
                            const Icon(Icons.open_in_new_rounded, size: 18),
                          ]),
                        ),
                      ),
                    ),
                  ),
                )).toList(),
              );
            }),
            const SizedBox(height: 30),
            Text('FEATURED MUSIC', style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant, letterSpacing: 1.2, fontWeight: FontWeight.w800,
            )),
            const SizedBox(height: 12),
            LayoutBuilder(builder: (context, constraints) {
              final columns = constraints.maxWidth >= 760 ? 3 : constraints.maxWidth >= 480 ? 2 : 1;
              final cardWidth = (constraints.maxWidth - (14 * (columns - 1))) / columns;
              return Wrap(
                spacing: 14,
                runSpacing: 14,
                children: _featured.map((item) {
                  final icon = item.$1 == 'artist' ? Icons.person_outline_rounded
                      : item.$1 == 'album' ? Icons.album_outlined : Icons.music_note_rounded;
                  return SizedBox(
                    width: cardWidth,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 104),
                      child: Card(
                        elevation: 0,
                        color: colors.surfaceContainer,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _openSpotify(context, item.$1, item.$4),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(children: [
                              CircleAvatar(
                                backgroundColor: colors.primaryContainer,
                                child: Icon(icon, color: colors.onPrimaryContainer),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.$2, softWrap: true,
                                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 4),
                                  Text(item.$3, softWrap: true,
                                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                                ],
                              )),
                              const SizedBox(width: 4),
                              const Icon(Icons.open_in_new_rounded, size: 18),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            }),
            const SizedBox(height: 16),
            Text('Selecting a playlist, track, album or artist opens it in Spotify. Playback availability is controlled by Spotify.',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _ArtworkPlaceholder extends StatelessWidget {
  const _ArtworkPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.album_rounded,
          size: 42,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}


class _SearchErrorPanel extends StatelessWidget {
  const _SearchErrorPanel({required this.state, this.onRetry});

  final SearchError state;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // Search results can have a short viewport on laptops or when browser
    // zoom is enabled. Let the message scroll instead of overflowing.
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 310;
        final iconSize = compact ? 46.0 : 54.0;
        final cardPadding = compact ? 16.0 : 22.0;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: colors.surfaceContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: colors.outlineVariant.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(cardPadding),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: iconSize,
                          height: iconSize,
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.music_off_rounded,
                            size: compact ? 24 : 27,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        SizedBox(height: compact ? 10 : 14),
                        Text(
                          state.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: compact ? 18 : null,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          state.errorMessage,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        if (state.details != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            state.details!,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (onRetry != null) ...[
                          SizedBox(height: compact ? 12 : 16),
                          FilledButton.icon(
                            onPressed: onRetry,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Try again'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 54, color: colors.primary.withValues(alpha: 0.85)),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoodChip extends StatelessWidget {
  const _MoodChip({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ActionChip(label: Text(label), onPressed: onPressed),
  );
}
