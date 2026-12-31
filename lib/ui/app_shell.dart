import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:spotify_emoodie/cubit/player_cubit.dart';
import 'package:spotify_emoodie/cubit/app_navigation_cubit.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:spotify_emoodie/ui/preview_player_bar.dart';
import 'package:spotify_emoodie/ui/search_screen.dart';
import 'spotify_embed_stub.dart'
    if (dart.library.html) 'spotify_embed_web.dart';

class EmoodieAppShell extends StatefulWidget {
  const EmoodieAppShell({
    super.key,
    required this.userEmail,
    required this.onLogout,
    required this.onConnectSpotify,
    this.spotifyStatus,
  });

  final String? userEmail;
  final VoidCallback onLogout;
  final VoidCallback onConnectSpotify;
  final String? spotifyStatus;

  @override
  State<EmoodieAppShell> createState() => _EmoodieAppShellState();
}

class _EmoodieAppShellState extends State<EmoodieAppShell> {

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(userEmail: widget.userEmail, spotifyStatus: widget.spotifyStatus, onConnectSpotify: widget.onConnectSpotify),
      SearchScreen(
        userEmail: widget.userEmail,
        onLogout: widget.onLogout,
        onConnectSpotify: widget.onConnectSpotify,
        spotifyStatus: widget.spotifyStatus,
      ),
      const _LibraryTab(),
      _ProfileTab(
        userEmail: widget.userEmail,
        spotifyStatus: widget.spotifyStatus,
        onLogout: widget.onLogout,
        onConnectSpotify: widget.onConnectSpotify,
      ),
    ];

    return BlocBuilder<AppNavigationCubit, int>(
      builder: (context, selectedIndex) => Scaffold(
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: context.read<AppNavigationCubit>().selectTab,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.library_music_outlined), selectedIcon: Icon(Icons.library_music), label: 'Library'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  const _HomeTab({this.userEmail, this.spotifyStatus, required this.onConnectSpotify});
  final String? userEmail;
  final String? spotifyStatus;
  final VoidCallback onConnectSpotify;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {

  static const moods = [
    ('😊', 'Happy', 'Mood Booster', '37i9dQZF1DX3rxVfibe1L0', Color(0xFFB8E994)),
    ('💙', 'Sad', 'Life Sucks', '37i9dQZF1DX3YSRoSdA634', Color(0xFF82CCDD)),
    ('🌙', 'Chill', 'Chill Hits', '37i9dQZF1DX4WYpdgoIcn6', Color(0xFF786FA6)),
    ('🎯', 'Focus', 'Deep Focus', '37i9dQZF1DWZeKCadgRdKQ', Color(0xFFF5CD79)),
    ('🔥', 'Workout', 'Beast Mode', '37i9dQZF1DX76Wlfdnj7AP', Color(0xFFE77F67)),
  ];

  // Curated Spotify links keep the Home screen useful while Spotify Web API
  // catalogue search is unavailable for this developer account.
  static const featured = [
    ('track', 'Blinding Lights', 'The Weeknd', '0VjIjW4GlUZAMYd2vXMi3b'),
    ('album', 'After Hours', 'The Weeknd', '4yP0hdKOZPNshxUOjY0cZj'),
    ('artist', 'The Weeknd', 'Artist profile', '1Xyo4u8uXC1ZmMpatF05PJ'),
  ];

  void _chooseMood(String name, String playlistId) {
    context.read<PlayerCubit>().selectQueue([
      {
        'id': playlistId,
        'type': 'playlist',
        'name': name,
        'artists': <Map<String, dynamic>>[],
        'external_urls': {'spotify': 'https://open.spotify.com/playlist/$playlistId'},
      },
    ]);
  }

  Future<void> _openSpotify(String type, String id) async {
    final uri = Uri.parse('https://open.spotify.com/$type/$id');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _featuredCard(BuildContext context, (String, String, String, String) item) {
    final type = item.$1;
    final id = item.$4;
    final colors = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      color: colors.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (kIsWeb)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SpotifyEmbedView(
                  key: ValueKey('home-$type-$id'),
                  trackId: id,
                  contentType: type,
                ),
              )
            else
              Container(
                height: 112,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  type == 'artist' ? Icons.person_rounded :
                  type == 'album' ? Icons.album_rounded : Icons.music_note_rounded,
                  size: 48,
                  color: colors.primary,
                ),
              ),
            const SizedBox(height: 10),
            Text(item.$2, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            Text(item.$3, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                )),
            if (!kIsWeb) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openSpotify(type, id),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Play in Spotify'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.graphic_eq_rounded, color: Color(0xFF1ED760), size: 28),
          SizedBox(width: 9),
          Text('Emoodie', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
        actions: [
          if (widget.userEmail != null)
            Padding(
              padding: const EdgeInsets.only(right: 18),
              child: Center(child: Text(widget.userEmail!, style: TextStyle(color: colors.primary), overflow: TextOverflow.ellipsis)),
            ),
        ],
      ),
      bottomNavigationBar: BlocBuilder<PlayerCubit, PlayerState>(
        builder: (context, playerState) {
          final track = playerState.currentTrack;
          if (track == null) return const SizedBox.shrink();
          return PreviewPlayerBar(
            key: ValueKey('mood-player-${track['id']}'),
            track: track,
            queue: playerState.queue,
            initialIndex: playerState.currentIndex,
          );
        },
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
              children: [
                Text('YOUR MUSIC, YOUR MOOD', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.primary, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text('Welcome to your music home', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.7)),
                const SizedBox(height: 8),
                Text(
                  widget.spotifyStatus == 'connected'
                      ? 'Spotify is connected. Choose something to listen to below.'
                      : 'Connect Spotify, then choose a track, album, artist or mood playlist.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
                ),
                if (widget.spotifyStatus != 'connected') ...[
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: widget.onConnectSpotify,
                    icon: const Icon(Icons.link_rounded),
                    label: const Text('Connect Spotify from Profile'),
                  ),
                ],
                const SizedBox(height: 28),
                Text('FEATURED MUSIC', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant, letterSpacing: 1.3, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                LayoutBuilder(builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 760 ? 3 : constraints.maxWidth >= 480 ? 2 : 1;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: featured.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: kIsWeb ? 270 : 230,
                    ),
                    itemBuilder: (context, index) => _featuredCard(context, featured[index]),
                  );
                }),
                const SizedBox(height: 28),
                Text('EXPLORE BY MOOD', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant, letterSpacing: 1.3, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                LayoutBuilder(builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 700 ? 3 : constraints.maxWidth >= 430 ? 2 : 1;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: moods.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      mainAxisExtent: 112,
                    ),
                    itemBuilder: (context, index) {
                      final mood = moods[index];
                      return Material(
                        color: mood.$5.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(18),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _chooseMood(mood.$3, mood.$4),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Row(children: [
                              Text(mood.$1, style: const TextStyle(fontSize: 32)),
                              const SizedBox(width: 14),
                              Expanded(child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(mood.$2, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 3),
                                  Text(mood.$3, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                                ],
                              )),
                              const Icon(Icons.play_circle_outline_rounded, size: 28),
                            ]),
                          ),
                        ),
                      );
                    },
                  );
                }),
                const SizedBox(height: 24),
                Card(
                  color: colors.surfaceContainer,
                  child: const Padding(
                    padding: EdgeInsets.all(18),
                    child: Row(children: [
                      Icon(Icons.info_outline_rounded),
                      SizedBox(width: 12),
                      Expanded(child: Text('Spotify playback is provided by Spotify. Availability and full-track playback depend on the listener’s Spotify account and Spotify’s player.')),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryTab extends StatelessWidget {
  const _LibraryTab();

  static const playlists = [
    ('😊', 'Happy Mood Booster', '37i9dQZF1DX3rxVfibe1L0'),
    ('💙', 'Sad Life Sucks', '37i9dQZF1DX3YSRoSdA634'),
    ('🌙', 'Chill Hits', '37i9dQZF1DX4WYpdgoIcn6'),
    ('🎯', 'Focus Deep Focus', '37i9dQZF1DWZeKCadgRdKQ'),
    ('🔥', 'Workout Beast Mode', '37i9dQZF1DX76Wlfdnj7AP'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Your Library')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('MOOD PLAYLISTS', style: Theme.of(context).textTheme.labelMedium?.copyWith(letterSpacing: 1.3, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        const SizedBox(height: 12),
        for (final playlist in playlists)
          Card(
            child: ListTile(
              leading: Text(playlist.$1, style: const TextStyle(fontSize: 28)),
              title: Text(playlist.$2, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Spotify playlist'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: () => launchUrl(Uri.parse('https://open.spotify.com/playlist/${playlist.$3}'), mode: LaunchMode.externalApplication),
            ),
          ),
      ],
    ),
  );
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({
    this.userEmail,
    this.spotifyStatus,
    required this.onLogout,
    required this.onConnectSpotify,
  });

  final String? userEmail;
  final String? spotifyStatus;
  final VoidCallback onLogout;
  final VoidCallback onConnectSpotify;

  static const Color _spotifyGreen = Color(0xFF1DB954);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final email = userEmail?.trim().isNotEmpty == true
        ? userEmail!.trim()
        : 'Emoodie user';
    final initial = email == 'Emoodie user'
        ? 'E'
        : email.substring(0, 1).toUpperCase();
    final connected = spotifyStatus == 'connected';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your profile'),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 24),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF244B37), Color(0xFF14251D), Color(0xFF171B19)],
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF1DB954).withValues(alpha: 0.18),
                          border: Border.all(color: _spotifyGreen, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Your Emoodie space',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        email,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.graphic_eq_rounded, color: _spotifyGreen, size: 17),
                            SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                'EMOODIE MEMBER',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  letterSpacing: 1.1,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'MUSIC CONNECTION',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: connected
                          ? _spotifyGreen.withValues(alpha: 0.45)
                          : colors.outlineVariant.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: _spotifyGreen.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.music_note_rounded, color: _spotifyGreen, size: 27),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Spotify', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                                const SizedBox(height: 3),
                                Text(
                                  connected ? 'Account authorization complete' : 'Bring your music into Emoodie',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            connected ? Icons.check_circle_rounded : Icons.link_rounded,
                            color: connected ? _spotifyGreen : colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: connected
                            ? OutlinedButton.icon(
                                onPressed: null,
                                icon: const Icon(Icons.verified_rounded),
                                label: const Text('Spotify connected'),
                              )
                            : FilledButton.icon(
                                onPressed: onConnectSpotify,
                                icon: const Icon(Icons.link_rounded),
                                label: const Text('Connect Spotify'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: _spotifyGreen,
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                              ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Playback and available features are still managed by Spotify and may depend on your Spotify plan.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'ACCOUNT',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.alternate_email_rounded),
                        title: const Text('Email address'),
                        subtitle: Text(email),
                      ),
                      Divider(height: 1, indent: 58, color: colors.outlineVariant.withValues(alpha: 0.45)),
                      const ListTile(
                        leading: Icon(Icons.shield_outlined),
                        title: Text('Account security'),
                        subtitle: Text('Your Emoodie account is protected by your sign-in password'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: onLogout,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log out'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.error,
                    side: BorderSide(color: colors.error.withValues(alpha: 0.55)),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 18),
                Center(
                  child: Text(
                    'Made for every mood. Powered by music.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
