import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/library_store.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import '../widgets/track_tile.dart';

class UserPlaylistScreen extends StatelessWidget {
  const UserPlaylistScreen({super.key, required this.playlistId});

  final String playlistId;

  @override
  Widget build(BuildContext context) {
    final AppScope scope = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: ListenableBuilder(
        listenable: scope.library,
        builder: (BuildContext context, Widget? child) {
          final UserPlaylist? playlist = scope.library.playlistById(playlistId);
          if (playlist == null) {
            return const EmptyView(
              icon: Icons.queue_music,
              title: 'Playlist not found',
              subtitle: 'It may have been deleted.',
            );
          }
          final List<Track> tracks = playlist.tracks;
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Artwork(url: playlist.artworkSmall(), size: 132, icon: Icons.queue_music),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text('PLAYLIST',
                              style: TextStyle(
                                  fontSize: 10.5,
                                  letterSpacing: 1.1,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.muted)),
                          const SizedBox(height: 6),
                          Text(
                            playlist.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.6,
                                height: 1.15),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            pluralSongs(tracks.length),
                            style: const TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: <Widget>[
                    Material(
                      color: tracks.isEmpty ? const Color(0xFF3A3A3A) : AppColors.accent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: tracks.isEmpty
                            ? null
                            : () => scope.player
                                .playQueue(tracks, 0, context: playlist.name),
                        child: const SizedBox(
                          width: 54,
                          height: 54,
                          child: Icon(Icons.play_arrow, color: Colors.black, size: 30),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    IconButton(
                      onPressed: tracks.isEmpty
                          ? null
                          : () {
                              final List<Track> shuffled = List<Track>.from(tracks)..shuffle();
                              scope.player
                                  .playQueue(shuffled, 0, context: playlist.name);
                            },
                      icon: const Icon(Icons.shuffle, color: AppColors.muted, size: 24),
                    ),
                    const Spacer(),
                    PopupMenuButton<String>(
                      color: AppColors.surfaceHigh,
                      icon: const Icon(Icons.more_vert, color: AppColors.muted),
                      onSelected: (String value) async {
                        if (value == 'rename') {
                          final String? name = await promptForName(
                            context,
                            title: 'Rename playlist',
                            initial: playlist.name,
                            confirmLabel: 'Save',
                          );
                          if (name != null && name.isNotEmpty) {
                            await scope.library.renamePlaylist(playlist.id, name);
                          }
                        } else if (value == 'delete') {
                          final bool? ok = await showDialog<bool>(
                            context: context,
                            builder: (BuildContext dialogContext) => AlertDialog(
                              title: const Text('Delete playlist?'),
                              content: Text(
                                  '"${playlist.name}" will be removed from this phone.'),
                              actions: <Widget>[
                                TextButton(
                                  onPressed: () => Navigator.of(dialogContext).pop(false),
                                  child: const Text('Cancel',
                                      style: TextStyle(color: AppColors.muted)),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.of(dialogContext).pop(true),
                                  child: const Text('Delete',
                                      style: TextStyle(color: AppColors.danger)),
                                ),
                              ],
                            ),
                          );
                          if (ok == true) {
                            await scope.library.deletePlaylist(playlist.id);
                            if (context.mounted) Navigator.of(context).pop();
                          }
                        }
                      },
                      itemBuilder: (BuildContext context) => const <PopupMenuEntry<String>>[
                        PopupMenuItem<String>(value: 'rename', child: Text('Rename playlist')),
                        PopupMenuItem<String>(value: 'delete', child: Text('Delete playlist')),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (tracks.isEmpty)
                const EmptyView(
                  icon: Icons.playlist_add,
                  title: 'No songs yet',
                  subtitle: 'Use the three dots on any track to add it here.',
                )
              else
                ...List<Widget>.generate(tracks.length, (int i) {
                  final Track track = tracks[i];
                  return TrackTile(
                    track: track,
                    index: i + 1,
                    onTap: () =>
                        scope.player.playQueue(tracks, i, context: playlist.name),
                    onMore: () => showTrackSheet(
                      context,
                      track,
                      removeFromPlaylistId: playlist.id,
                    ),
                    trailingText: formatDurationMs(track.durationMs),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}
