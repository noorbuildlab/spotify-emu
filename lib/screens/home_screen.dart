import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/soundcloud_api.dart';
import '../models.dart';
import '../text_dir.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import 'playlist_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _started = false;
  bool _loading = true;
  bool _error = false;
  String _errorMessage = 'Could not reach SoundCloud.';
  List<Track> _trending = <Track>[];
  List<Track> _arabic = <Track>[];
  List<Track> _hiphop = <Track>[];
  List<Track> _electronic = <Track>[];
  List<Playlist> _playlists = <Playlist>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<List<T>> _safe<T>(Future<List<T>> future) async {
    try {
      return await future;
    } catch (error) {
      if (error is ApiException) _errorMessage = error.message;
      return <T>[];
    }
  }

  Future<void> _load() async {
    final AppScope scope = AppScope.of(context);
    if (mounted) {
      setState(() {
        _loading = true;
        _error = false;
      });
    }
    final List<dynamic> results = await Future.wait<dynamic>(<Future<dynamic>>[
      _safe<Track>(scope.api.charts(limit: 20)),
      _safe<Track>(scope.api.searchTracks('عربي', limit: 20)),
      _safe<Track>(scope.api.searchTracks('hip hop', limit: 20)),
      _safe<Track>(scope.api.searchTracks('electronic', limit: 20)),
      _safe<Playlist>(scope.api.searchPlaylists('عربي', limit: 12)),
    ]);
    if (!mounted) return;
    setState(() {
      _trending = results[0] as List<Track>;
      _arabic = results[1] as List<Track>;
      _hiphop = results[2] as List<Track>;
      _electronic = results[3] as List<Track>;
      _playlists = results[4] as List<Playlist>;
      _loading = false;
      _error = _trending.isEmpty && _arabic.isEmpty && _playlists.isEmpty;
    });
  }

  String get _greeting {
    final int hour = DateTime.now().hour;
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 18) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }

  void _playTracks(List<Track> tracks, int index, String contextLabel) {
    AppScope.of(context).player.playQueue(tracks, index, context: contextLabel);
  }

  @override
  Widget build(BuildContext context) {
    final AppScope scope = AppScope.of(context);
    return ListenableBuilder(
      listenable: scope.library,
      builder: (BuildContext context, Widget? child) {
        return RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surfaceHigh,
          onRefresh: _load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverAppBar(
                pinned: true,
                backgroundColor: AppColors.bg,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                toolbarHeight: 62,
                titleSpacing: 16,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      _greeting,
                      style: const TextStyle(
                        fontSize: 10.5,
                        letterSpacing: 1.1,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      scope.library.hasName ? scope.library.displayName : 'Welcome',
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ],
                ),
                actions: <Widget>[
                  IconButton(
                    icon: const Icon(Icons.settings_outlined, color: AppColors.text),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
              ..._content(scope),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _content(AppScope scope) {
    if (_loading) {
      return <Widget>[
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        const SliverToBoxAdapter(child: TrackListSkeleton(rows: 4)),
        const SliverToBoxAdapter(child: CardRowSkeleton()),
        const SliverToBoxAdapter(child: CardRowSkeleton()),
      ];
    }
    if (_error) {
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorView(message: _errorMessage, onRetry: _load),
        ),
      ];
    }
    final List<Track> recent = scope.library.recent;
    final List<Widget> slivers = <Widget>[];
    if (_trending.isNotEmpty) {
      slivers.add(_quickGrid(scope, _trending.take(6).toList()));
    }
    if (recent.isNotEmpty) {
      slivers.add(_trackRow('Recently played', recent.take(12).toList()));
    }
    if (_trending.isNotEmpty) {
      slivers.add(_trackRow('Trending now', _trending));
    }
    if (_arabic.isNotEmpty) {
      slivers.add(_trackRow('Arabic', _arabic));
    }
    if (_playlists.isNotEmpty) {
      slivers.add(_playlistRow('Arabic playlists', _playlists));
    }
    if (_hiphop.isNotEmpty) {
      slivers.add(_trackRow('Hip-Hop', _hiphop));
    }
    if (_electronic.isNotEmpty) {
      slivers.add(_trackRow('Electronic', _electronic));
    }
    if (slivers.isEmpty) {
      slivers.add(const SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyView(
          icon: Icons.music_off,
          title: 'Nothing to play yet',
          subtitle: 'Pull down to try the catalogue again.',
        ),
      ));
    }
    return slivers;
  }

  Widget _quickGrid(AppScope scope, List<Track> tracks) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: 56,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: tracks.length,
          itemBuilder: (BuildContext context, int i) {
            final Track track = tracks[i];
            return Material(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(4),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _playTracks(tracks, i, 'Trending now'),
                child: Row(
                  children: <Widget>[
                    Artwork(url: track.artworkSmall(), size: 56, radius: 0),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        track.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: dirOf(track.title),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _trackRow(String title, List<Track> tracks) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(title: title),
          SizedBox(
            height: 216,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: tracks.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int i) {
                final Track track = tracks[i];
                return MediaCard(
                  title: track.title,
                  subtitle: track.artistName,
                  artworkUrl: track.artworkMedium(),
                  onTap: () => _playTracks(tracks, i, title),
                  onLongPress: () => showTrackSheet(context, track),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _playlistRow(String title, List<Playlist> playlists) {
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(title: title),
          SizedBox(
            height: 216,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: playlists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (BuildContext context, int i) {
                final Playlist playlist = playlists[i];
                return MediaCard(
                  title: playlist.title,
                  subtitle: '${playlist.userName} · ${pluralSongs(playlist.trackCount)}',
                  artworkUrl: playlist.artworkSmall(),
                  icon: Icons.queue_music,
                  badge: 'PLAYLIST',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PlaylistScreen(playlistId: playlist.id),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
