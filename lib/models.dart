/// Data model for the SoundCloud catalogue, shaped the way the UI wants it:
/// a SoundCloud user is an artist, a SoundCloud set is a playlist, a track is
/// a song.

/// Set from Settings; when on, the UI asks for the smaller cover art.
bool kDataSaver = false;

String? artworkAt(String? url, String size) {
  if (url == null || url.isEmpty) return null;
  if (url.contains('-large.')) {
    return url.replaceAll('-large.', '-$size.');
  }
  if (url.contains('-t500x500.')) {
    return url.replaceAll('-t500x500.', '-$size.');
  }
  if (url.contains('-t200x200.')) {
    return url.replaceAll('-t200x200.', '-$size.');
  }
  return url;
}

String formatDurationMs(int ms) {
  if (ms <= 0) return '0:00';
  final Duration d = Duration(milliseconds: ms);
  final int minutes = d.inMinutes;
  final int seconds = d.inSeconds.remainder(60);
  if (minutes >= 60) {
    final int hours = minutes ~/ 60;
    final int rem = minutes.remainder(60);
    return '$hours:${rem.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

String compactCount(int n) {
  if (n < 1000) return '$n';
  if (n < 1000000) {
    final double v = n / 1000;
    return '${v.toStringAsFixed(v >= 100 ? 0 : 1)}K';
  }
  final double v = n / 1000000;
  return '${v.toStringAsFixed(v >= 100 ? 0 : 1)}M';
}

String pluralSongs(int n) => n == 1 ? '1 song' : '$n songs';

class Transcoding {
  Transcoding({required this.preset, required this.url, required this.mimeType});

  final String preset;
  final String url;
  final String mimeType;

  factory Transcoding.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> format =
        json['format'] is Map ? Map<String, dynamic>.from(json['format'] as Map) : <String, dynamic>{};
    return Transcoding(
      preset: (json['preset'] ?? '') as String,
      url: (json['url'] ?? '') as String,
      mimeType: (format['mime_type'] ?? '') as String,
    );
  }
}

class Track {
  Track({
    required this.id,
    required this.title,
    required this.durationMs,
    required this.artistName,
    this.artistId,
    this.artistAvatar,
    this.artworkUrl,
    this.genre = '',
    this.playCount = 0,
    this.likes = 0,
    this.releaseDate,
    this.permalinkUrl,
    this.streamable = true,
    this.transcodings = const <Transcoding>[],
    this.trackAuthorization,
  });

  final int id;
  final String title;
  final int durationMs;
  final String artistName;
  final int? artistId;
  final String? artistAvatar;
  final String? artworkUrl;
  final String genre;
  final int playCount;
  final int likes;
  final String? releaseDate;
  final String? permalinkUrl;
  final bool streamable;
  final List<Transcoding> transcodings;
  final String? trackAuthorization;

  Duration get duration => Duration(milliseconds: durationMs);

  String? artworkSmall() => artworkAt(artworkUrl, 't200x200') ?? artworkAt(artistAvatar, 't200x200');
  String? artworkMedium() {
    final String size = kDataSaver ? 't200x200' : 't500x500';
    return artworkAt(artworkUrl, size) ?? artworkAt(artistAvatar, size);
  }
  String? artworkLarge() => artworkAt(artworkUrl, 't500x500') ?? artworkAt(artistAvatar, 't500x500');

  factory Track.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> user =
        json['user'] is Map ? Map<String, dynamic>.from(json['user'] as Map) : <String, dynamic>{};
    final Map<String, dynamic> media =
        json['media'] is Map ? Map<String, dynamic>.from(json['media'] as Map) : <String, dynamic>{};
    final List<Transcoding> transcodings = <Transcoding>[];
    final dynamic raw = media['transcodings'];
    if (raw is List) {
      for (final dynamic item in raw) {
        if (item is Map) {
          transcodings.add(Transcoding.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    final String rawTitle = (json['title'] as String?)?.trim() ?? '';
    return Track(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: rawTitle.isEmpty ? 'Untitled' : rawTitle,
      durationMs: (json['duration'] as num?)?.toInt() ?? 0,
      artistName: ((user['username'] as String?)?.trim().isNotEmpty ?? false)
          ? user['username'] as String
          : 'Unknown artist',
      artistId: (user['id'] as num?)?.toInt(),
      artistAvatar: user['avatar_url'] as String?,
      artworkUrl: json['artwork_url'] as String?,
      genre: (json['genre'] as String?) ?? '',
      playCount: (json['playback_count'] as num?)?.toInt() ?? 0,
      likes: (json['likes_count'] as num?)?.toInt() ?? 0,
      releaseDate: json['release_date'] as String?,
      permalinkUrl: json['permalink_url'] as String?,
      streamable: (json['streamable'] as bool?) ?? true,
      transcodings: transcodings,
      trackAuthorization: json['track_authorization'] as String?,
    );
  }

  /// A trimmed form for local storage: no stream data, which is always
  /// resolved fresh at play time.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'title': title,
        'duration': durationMs,
        'user': <String, dynamic>{
          'id': artistId,
          'username': artistName,
          'avatar_url': artistAvatar,
        },
        'artwork_url': artworkUrl,
        'genre': genre,
        'playback_count': playCount,
        'likes_count': likes,
        'release_date': releaseDate,
        'permalink_url': permalinkUrl,
        'streamable': streamable,
      };
}

class Artist {
  Artist({
    required this.id,
    required this.name,
    this.fullName,
    this.avatarUrl,
    this.followers = 0,
    this.trackCount = 0,
    this.permalinkUrl,
    this.bio,
  });

  final int id;
  final String name;
  final String? fullName;
  final String? avatarUrl;
  final int followers;
  final int trackCount;
  final String? permalinkUrl;
  final String? bio;

  String get displayName {
    final String? f = fullName?.trim();
    if (f != null && f.isNotEmpty) return f;
    return name;
  }

  String? avatarSmall() => artworkAt(avatarUrl, 't200x200');
  String? avatarLarge() => artworkAt(avatarUrl, 't500x500');

  factory Artist.fromJson(Map<String, dynamic> json) => Artist(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: ((json['username'] as String?)?.trim().isNotEmpty ?? false)
            ? json['username'] as String
            : 'Unknown artist',
        fullName: json['full_name'] as String?,
        avatarUrl: json['avatar_url'] as String?,
        followers: (json['followers_count'] as num?)?.toInt() ?? 0,
        trackCount: (json['track_count'] as num?)?.toInt() ?? 0,
        permalinkUrl: json['permalink_url'] as String?,
        bio: json['description'] as String?,
      );
}

class Playlist {
  Playlist({
    required this.id,
    required this.title,
    required this.trackCount,
    required this.userName,
    this.artworkUrl,
    this.userId,
    this.userAvatar,
    this.durationMs = 0,
    this.isAlbum = false,
    this.tracks = const <Track>[],
    this.permalinkUrl,
  });

  final int id;
  final String title;
  final int trackCount;
  final String userName;
  final String? artworkUrl;
  final int? userId;
  final String? userAvatar;
  final int durationMs;
  final bool isAlbum;
  final List<Track> tracks;
  final String? permalinkUrl;

  String? artworkSmall() => artworkAt(artworkUrl, 't200x200') ?? artworkAt(userAvatar, 't200x200');
  String? artworkLarge() => artworkAt(artworkUrl, 't500x500') ?? artworkAt(userAvatar, 't500x500');

  factory Playlist.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic> user =
        json['user'] is Map ? Map<String, dynamic>.from(json['user'] as Map) : <String, dynamic>{};
    final List<Track> tracks = <Track>[];
    final dynamic raw = json['tracks'];
    if (raw is List) {
      for (final dynamic item in raw) {
        if (item is Map) {
          final dynamic nested = item['track'];
          final Map<String, dynamic> source =
              nested is Map ? Map<String, dynamic>.from(nested) : Map<String, dynamic>.from(item);
          final Track t = Track.fromJson(source);
          if (t.id != 0) tracks.add(t);
        }
      }
    }
    final String rawTitle = (json['title'] as String?)?.trim() ?? '';
    return Playlist(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: rawTitle.isEmpty ? 'Untitled playlist' : rawTitle,
      trackCount: (json['track_count'] as num?)?.toInt() ?? tracks.length,
      userName: ((user['username'] as String?)?.trim().isNotEmpty ?? false)
          ? user['username'] as String
          : 'SoundCloud',
      artworkUrl: json['artwork_url'] as String?,
      userId: (user['id'] as num?)?.toInt(),
      userAvatar: user['avatar_url'] as String?,
      durationMs: (json['duration'] as num?)?.toInt() ?? 0,
      isAlbum: (json['is_album'] as bool?) ?? false,
      tracks: tracks,
      permalinkUrl: json['permalink_url'] as String?,
    );
  }
}

class SearchResults {
  SearchResults({
    required this.tracks,
    required this.artists,
    required this.playlists,
  });

  final List<Track> tracks;
  final List<Artist> artists;
  final List<Playlist> playlists;

  bool get isEmpty => tracks.isEmpty && artists.isEmpty && playlists.isEmpty;
  int get total => tracks.length + artists.length + playlists.length;
}
