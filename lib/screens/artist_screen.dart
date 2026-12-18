import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/soundcloud_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/collection_header.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import '../widgets/track_tile.dart';

class ArtistScreen extends StatefulWidget {
  const ArtistScreen({super.key, required this.artistId, this.initial});

  final int artistId;
  final Artist? initial;

  @override
  State<ArtistScreen> createState() => _ArtistScreenState();
}

class _ArtistScreenState extends State<ArtistScreen> {
  bool _started = false;
  bool _loading = true;
  String? _error;
  Artist? _artist;
  List<Track> _tracks = <Track>[];

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _artist = widget.initial;
      _loading = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    final SoundCloudApi api = AppScope.of(context).api;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final Artist artist = await api.artist(widget.artistId);
      final List<Track> tracks = await api.artistTracks(widget.artistId, limit: 50);
      if (!mounted) return;
      setState(() {
        _artist = artist;
        _tracks = tracks;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException ? error.message : 'Could not load this artist.';
        _loading = false;
      });
    }
  }

  void _playAll({bool shuffled = false}) {
    if (_tracks.isEmpty) return;
    final List<Track> queue = List<Track>.from(_tracks);
    if (shuffled) queue.shuffle();
    AppScope.of(context)
        .player
        .playQueue(queue, 0, context: _artist?.displayName ?? 'Artist');
  }

  @override
  Widget build(BuildContext context) {
    final Artist? artist = _artist;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          artist?.displayName ?? 'Artist',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: _body(artist),
    );
  }

  Widget _body(Artist? artist) {
    if (_error != null && artist == null) {
      return ListView(children: <Widget>[ErrorView(message: _error!, onRetry: _load)]);
    }
    if (artist == null) {
      return const SingleChildScrollView(child: TrackListSkeleton(rows: 8));
    }
    final String meta = 'Artist · ${compactCount(artist.followers)} followers · '
        '${artist.trackCount == 1 ? '1 track' : '${artist.trackCount} tracks'}';
    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surfaceHigh,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 32),
        children: <Widget>[
          CollectionHeader(
            title: artist.displayName,
            artworkUrl: artist.avatarLarge(),
            kindLabel: 'Artist',
            meta: meta,
            circle: true,
            icon: Icons.person,
            onPlay: _tracks.isEmpty ? null : () => _playAll(),
            onShuffle: _tracks.isEmpty ? null : () => _playAll(shuffled: true),
          ),
          if (_loading && _tracks.isEmpty)
            const TrackListSkeleton(rows: 6)
          else if (_tracks.isEmpty)
            const EmptyView(
              icon: Icons.music_off,
              title: 'No tracks here',
              subtitle: 'This artist has nothing public to play.',
            )
          else ...<Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Text('Tracks',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
            ),
            ...List<Widget>.generate(_tracks.length, (int i) {
              final Track track = _tracks[i];
              return TrackTile(
                track: track,
                index: i + 1,
                onTap: () => AppScope.of(context).player.playQueue(
                      _tracks,
                      i,
                      context: artist.displayName,
                    ),
                onMore: () => showTrackSheet(context, track),
                trailingText: formatDurationMs(track.durationMs),
              );
            }),
          ],
        ],
      ),
    );
  }
}
