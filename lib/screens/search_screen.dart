import 'dart:async';

import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/soundcloud_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_screen.dart';

class _Genre {
  const _Genre(this.label, this.query, this.color);
  final String label;
  final String query;
  final Color color;
}

const List<_Genre> _genres = <_Genre>[
  _Genre('عربي', 'عربي', Color(0xFFE13300)),
  _Genre('مهرجانات', 'مهرجانات', Color(0xFF8D67AB)),
  _Genre('Hip-Hop', 'hip hop', Color(0xFFBA5D07)),
  _Genre('Electronic', 'electronic', Color(0xFF158A08)),
  _Genre('Lo-Fi', 'lofi', Color(0xFF503750)),
  _Genre('Pop', 'pop', Color(0xFF148A08)),
  _Genre('Rock', 'rock', Color(0xFFE8115B)),
  _Genre('R&B', 'rnb', Color(0xFF477D95)),
  _Genre('Chill', 'chill', Color(0xFF0D73EC)),
  _Genre('House', 'house', Color(0xFF1E3264)),
];

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  int _requestId = 0;

  String _query = '';
  bool _loading = false;
  String? _error;
  SearchResults? _results;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    final String query = value.trim();
    if (query.isEmpty) {
      setState(() {
        _query = '';
        _results = null;
        _loading = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 420), () => _run(query));
  }

  Future<void> _run(String query) async {
    final int id = ++_requestId;
    setState(() {
      _query = query;
      _loading = true;
      _error = null;
    });
    try {
      final SearchResults results = await AppScope.of(context).api.search(query);
      if (!mounted || id != _requestId) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || id != _requestId) return;
      setState(() {
        _error = error is ApiException ? error.message : 'Search is not working right now.';
        _loading = false;
      });
    }
  }

  void _submitGenre(_Genre genre) {
    _controller.text = genre.query;
    _controller.selection =
        TextSelection.collapsed(offset: _controller.text.length);
    _debounce?.cancel();
    _run(genre.query);
  }

  void _play(List<Track> tracks, int index, String contextLabel) {
    AppScope.of(context).player.playQueue(tracks, index, context: contextLabel);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: <Widget>[
              const Text(
                'Search',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.6),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: <Widget>[
                const Icon(Icons.search, color: AppColors.text, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onChanged: _onChanged,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 15, color: AppColors.text),
                    decoration: const InputDecoration.collapsed(
                      hintText: 'What do you want to listen to?',
                      hintStyle: TextStyle(color: AppColors.faint, fontSize: 15),
                    ),
                  ),
                ),
                if (_query.isNotEmpty || _controller.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _controller.clear();
                      _onChanged('');
                    },
                    child: const Icon(Icons.close, color: AppColors.muted, size: 20),
                  ),
              ],
            ),
          ),
        ),
        Expanded(child: _body()),
      ],
    );
  }

  Widget _body() {
    if (_loading) {
      return const SingleChildScrollView(child: TrackListSkeleton(rows: 8));
    }
    if (_error != null) {
      return ListView(
        children: <Widget>[
          ErrorView(message: _error!, onRetry: () => _run(_query)),
        ],
      );
    }
    if (_query.isEmpty) return _browse();
    final SearchResults? results = _results;
    if (results == null) return const SizedBox.shrink();
    if (results.isEmpty) {
      return ListView(
        children: <Widget>[
          EmptyView(
            icon: Icons.search_off,
            title: 'No results for "$_query"',
            subtitle: 'Check the spelling, or try the artist name in Arabic.',
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: <Widget>[
        if (results.tracks.isNotEmpty) ...<Widget>[
          const _GroupHeader('Songs'),
          ...List<Widget>.generate(results.tracks.length, (int i) {
            final Track track = results.tracks[i];
            return TrackTile(
              track: track,
              showArtwork: true,
              onTap: () => _play(results.tracks, i, 'Search: $_query'),
              onMore: () => showTrackSheet(context, track),
            );
          }),
        ],
        if (results.artists.isNotEmpty) ...<Widget>[
          const _GroupHeader('Artists'),
          ...List<Widget>.generate(results.artists.length, (int i) {
            final Artist artist = results.artists[i];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: Artwork(
                url: artist.avatarSmall(),
                size: 48,
                radius: 24,
                icon: Icons.person,
              ),
              title: Text(artist.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                artist.trackCount == 1 ? 'Artist · 1 track' : 'Artist · ${artist.trackCount} tracks',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ArtistScreen(artistId: artist.id, initial: artist),
                ),
              ),
            );
          }),
        ],
        if (results.playlists.isNotEmpty) ...<Widget>[
          const _GroupHeader('Playlists'),
          ...List<Widget>.generate(results.playlists.length, (int i) {
            final Playlist playlist = results.playlists[i];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: Artwork(url: playlist.artworkSmall(), size: 48, icon: Icons.queue_music),
              title: Text(playlist.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                '${playlist.userName} · ${pluralSongs(playlist.trackCount)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PlaylistScreen(playlistId: playlist.id),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _browse() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('Browse all',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.9,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: _genres.length,
          itemBuilder: (BuildContext context, int i) {
            final _Genre genre = _genres[i];
            return GestureDetector(
              onTap: () => _submitGenre(genre),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: genre.color,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  genre.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(
        title,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -0.3),
      ),
    );
  }
}
