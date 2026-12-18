import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/soundcloud_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/collection_header.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';

class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key, required this.playlistId, this.initial});

  final int playlistId;
  final Playlist? initial;

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  bool _started = false;
  bool _loading = true;
  String? _error;
  Playlist? _playlist;

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _playlist = widget.initial;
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
      final Playlist playlist = await api.playlist(widget.playlistId);
      if (!mounted) return;
      setState(() {
        _playlist = playlist;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error is ApiException ? error.message : 'Could not load this playlist.';
        _loading = false;
      });
    }
  }

  void _playAll(List<Track> tracks, {bool shuffled = false}) {
    if (tracks.isEmpty) return;
    final List<Track> queue = List<Track>.from(tracks);
    if (shuffled) queue.shuffle();
    AppScope.of(context)
        .player
        .playQueue(queue, 0, context: _playlist?.title ?? 'Playlist');
  }

  @override
  Widget build(BuildContext context) {
    final Playlist? playlist = _playlist;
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
          playlist?.title ?? 'Playlist',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: _body(playlist),
    );
  }

  Widget _body(Playlist? playlist) {
    if (_error != null && playlist == null) {
      return ListView(
        children: <Widget>[ErrorView(message: _error!, onRetry: _load)],
      );
    }
    if (playlist == null) {
      return const SingleChildScrollView(child: TrackListSkeleton(rows: 8));
    }
    final List<Track> tracks = playlist.tracks;
    final Duration total = Duration(milliseconds: playlist.durationMs);
    final String meta =
        '${playlist.userName} · ${pluralSongs(tracks.isEmpty ? playlist.trackCount : tracks.length)}'
        '${total.inMinutes > 0 ? ' · ${total.inMinutes} min' : ''}';
    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surfaceHigh,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 32),
        children: <Widget>[
          CollectionHeader(
            title: playlist.title,
            artworkUrl: playlist.artworkLarge(),
            kindLabel: 'Playlist',
            meta: meta,
            onPlay: tracks.isEmpty ? null : () => _playAll(tracks),
            onShuffle: tracks.isEmpty ? null : () => _playAll(tracks, shuffled: true),
          ),
          if (_loading && tracks.isEmpty)
            const TrackListSkeleton(rows: 6)
          else if (tracks.isEmpty)
            const EmptyView(
              icon: Icons.queue_music,
              title: 'This playlist is empty',
              subtitle: 'The uploader has not added any playable tracks.',
            )
          else ...<Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: <Widget>[
                  SizedBox(
                    width: 26,
                    child: Text('#', style: TextStyle(fontSize: 12, color: AppColors.faint)),
                  ),
                  const SizedBox(width: 60),
                  const Text('TITLE',
                      style: TextStyle(fontSize: 11, letterSpacing: 0.8, color: AppColors.faint)),
                  const Spacer(),
                  const Icon(Icons.schedule, size: 14, color: AppColors.faint),
                  const SizedBox(width: 22),
                ],
              ),
            ),
            const Divider(color: AppColors.divider, height: 1),
            ...List<Widget>.generate(tracks.length, (int i) {
              final Track track = tracks[i];
              return TrackTile(
                track: track,
                index: i + 1,
                showArtwork: true,
                onTap: () => _playTrackAt(tracks, i),
                onMore: () => showTrackSheet(context, track),
                trailingText: formatDurationMs(track.durationMs),
              );
            }),
            if (playlist.userId != null)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: Artwork(url: playlist.userAvatar, size: 44, radius: 22, icon: Icons.person),
                title: Text(playlist.userName,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                subtitle: const Text('View artist',
                    style: TextStyle(fontSize: 12, color: AppColors.muted)),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ArtistScreen(artistId: playlist.userId!),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  void _playTrackAt(List<Track> tracks, int index) {
    AppScope.of(context)
        .player
        .playQueue(tracks, index, context: _playlist?.title ?? 'Playlist');
  }
}
