import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/library_store.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import '../widgets/track_tile.dart';
import 'liked_songs_screen.dart';
import 'settings_screen.dart';
import 'user_playlist_screen.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppScope scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.library,
      builder: (BuildContext context, Widget? child) {
        final LibraryStore library = scope.library;
        final List<UserPlaylist> playlists = library.playlists;
        final List<Track> recent = library.recent;
        return CustomScrollView(
          slivers: <Widget>[
            SliverAppBar(
              pinned: true,
              backgroundColor: AppColors.bg,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              toolbarHeight: 62,
              titleSpacing: 16,
              title: const Text(
                'Your Library',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, letterSpacing: -0.6),
              ),
              actions: <Widget>[
                IconButton(
                  icon: const Icon(Icons.add, color: AppColors.text),
                  onPressed: () => _createPlaylist(context),
                ),
                IconButton(
                  icon: const Icon(Icons.settings_outlined, color: AppColors.text),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                  ),
                ),
                const SizedBox(width: 4),
              ],
            ),
            SliverToBoxAdapter(
              child: _LikedTile(
                count: library.liked.length,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LikedSongsScreen()),
                ),
              ),
            ),
            if (playlists.isNotEmpty) ...<Widget>[
              const SliverToBoxAdapter(
                child: SectionHeader(title: 'Playlists', padding: EdgeInsets.fromLTRB(16, 18, 16, 4)),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int i) {
                    final UserPlaylist playlist = playlists[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                      leading: Artwork(
                        url: playlist.artworkSmall(),
                        size: 52,
                        icon: Icons.queue_music,
                      ),
                      title: Text(playlist.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                      subtitle: Text(
                        'Playlist · ${pluralSongs(playlist.tracks.length)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => UserPlaylistScreen(playlistId: playlist.id),
                        ),
                      ),
                    );
                  },
                  childCount: playlists.length,
                ),
              ),
            ],
            if (recent.isNotEmpty) ...<Widget>[
              const SliverToBoxAdapter(
                child: SectionHeader(
                    title: 'Recently played', padding: EdgeInsets.fromLTRB(16, 18, 16, 4)),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (BuildContext context, int i) {
                    final Track track = recent[i];
                    return TrackTile(
                      track: track,
                      onTap: () => scope.player.playQueue(recent, i, context: 'Recently played'),
                      onMore: () => showTrackSheet(context, track),
                    );
                  },
                  childCount: recent.length > 15 ? 15 : recent.length,
                ),
              ),
            ],
            if (playlists.isEmpty && recent.isEmpty && library.liked.isEmpty)
              const SliverToBoxAdapter(
                child: EmptyView(
                  icon: Icons.library_music_outlined,
                  title: 'Your library is empty',
                  subtitle: 'Like a song, or make a playlist, and it lands here.',
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        );
      },
    );
  }

  Future<void> _createPlaylist(BuildContext context) async {
    final String? name = await promptForName(context, title: 'New playlist', hint: 'Playlist name');
    if (name == null || name.isEmpty) return;
    final AppScope scope = AppScope.of(context);
    final UserPlaylist playlist = await scope.library.createPlaylist(name);
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => UserPlaylistScreen(playlistId: playlist.id)),
    );
  }
}

class _LikedTile extends StatelessWidget {
  const _LikedTile({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Row(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.all(Radius.circular(4)),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[AppColors.likedGradientStart, AppColors.likedGradientEnd],
                ),
              ),
              child: const Icon(Icons.favorite, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('Liked Songs',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(
                    'Playlist · ${pluralSongs(count)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
