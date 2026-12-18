import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/library_store.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import '../widgets/track_tile.dart';

class LikedSongsScreen extends StatelessWidget {
  const LikedSongsScreen({super.key});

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
        title: const Text('Liked Songs',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      body: ListenableBuilder(
        listenable: scope.library,
        builder: (BuildContext context, Widget? child) {
          final LibraryStore library = scope.library;
          final List<Track> tracks = library.liked;
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: <Widget>[
                    Container(
                      width: 132,
                      height: 132,
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.circular(4)),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: <Color>[
                            AppColors.likedGradientStart,
                            AppColors.likedGradientEnd,
                          ],
                        ),
                      ),
                      child: const Icon(Icons.favorite, color: Colors.white, size: 46),
                    ),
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
                          const Text('Liked Songs',
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6)),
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
                            : () => scope.player.playQueue(tracks, 0, context: 'Liked Songs'),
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
                              scope.player.playQueue(shuffled, 0, context: 'Liked Songs');
                            },
                      icon: const Icon(Icons.shuffle, color: AppColors.muted, size: 24),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (tracks.isEmpty)
                const EmptyView(
                  icon: Icons.favorite_border,
                  title: 'Songs you like live here',
                  subtitle: 'Tap the heart on any track to save it.',
                )
              else
                ...List<Widget>.generate(tracks.length, (int i) {
                  final Track track = tracks[i];
                  return TrackTile(
                    track: track,
                    index: i + 1,
                    onTap: () => scope.player.playQueue(tracks, i, context: 'Liked Songs'),
                    onMore: () => showTrackSheet(context, track),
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
