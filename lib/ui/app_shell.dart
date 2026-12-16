import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:spotify_emoodie/ui/preview_player_bar.dart';
import 'package:spotify_emoodie/ui/search_screen.dart';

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
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(userEmail: widget.userEmail),
      SearchScreen(
        userEmail: widget.userEmail,
        onLogout: widget.onLogout,
        onConnectSpotify: widget.onConnectSpotify,
        spotifyStatus: widget.spotifyStatus,
      ),
      const _LibraryTab(),
      _ProfileTab(
        userEmail: widget.userEmail,
        onLogout: widget.onLogout,
        onConnectSpotify: widget.onConnectSpotify,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.library_music_outlined), selectedIcon: Icon(Icons.library_music), label: 'Library'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  const _HomeTab({this.userEmail});
  final String? userEmail;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  Map<String, dynamic>? _selectedPlaylist;

  static const moods = [
    ('😊', 'Happy', 'Mood Booster', '37i9dQZF1DX3rxVfibe1L0', Color(0xFFB8E994)),
    ('💙', 'Sad', 'Life Sucks', '37i9dQZF1DX3YSRoSdA634', Color(0xFF82CCDD)),
    ('🌙', 'Chill', 'Chill Hits', '37i9dQZF1DX4WYpdgoIcn6', Color(0xFF786FA6)),
    ('🎯', 'Focus', 'Deep Focus', '37i9dQZF1DWZeKCadgRdKQ', Color(0xFFF5CD79)),
    ('🔥', 'Workout', 'Beast Mode', '37i9dQZF1DX76Wlfdnj7AP', Color(0xFFE77F67)),
  ];

  void _chooseMood(String name, String playlistId) {
    setState(() {
      _selectedPlaylist = {
        'id': playlistId,
        'type': 'playlist',
        'name': name,
        'artists': <Map<String, dynamic>>[],
        'external_urls': {'spotify': 'https://open.spotify.com/playlist/$playlistId'},
      };
    });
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
      bottomNavigationBar: _selectedPlaylist == null
          ? null
          : PreviewPlayerBar(track: _selectedPlaylist!),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
              children: [
                Text('YOUR MUSIC, YOUR MOOD', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colors.primary, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text('How are you feeling today?', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.7)),
                const SizedBox(height: 8),
                Text('Pick a mood and find a soundtrack that fits the moment.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant)),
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
                const SizedBox(height: 28),
                Card(
                  color: colors.surfaceContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(children: [
                      Icon(Icons.headphones_rounded, color: colors.primary, size: 30),
                      const SizedBox(width: 14),
                      const Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Keep the music going', style: TextStyle(fontWeight: FontWeight.w800)),
                          SizedBox(height: 4),
                          Text('Open Search to find tracks, artists and albums.'),
                        ],
                      )),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16),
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
  const _ProfileTab({this.userEmail, required this.onLogout, required this.onConnectSpotify});
  final String? userEmail;
  final VoidCallback onLogout;
  final VoidCallback onConnectSpotify;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profile')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const CircleAvatar(radius: 38, child: Icon(Icons.person, size: 38)),
        const SizedBox(height: 14),
        Center(child: Text(userEmail ?? 'Emoodie user', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
        const SizedBox(height: 26),
        Card(child: ListTile(leading: const Icon(Icons.link_rounded), title: const Text('Connect Spotify'), subtitle: const Text('Link your Spotify account'), onTap: onConnectSpotify)),
        const SizedBox(height: 8),
        Card(child: ListTile(leading: const Icon(Icons.logout_rounded), title: const Text('Log out'), onTap: onLogout)),
      ],
    ),
  );
}
