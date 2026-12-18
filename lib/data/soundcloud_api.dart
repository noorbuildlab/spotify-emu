import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class _CacheEntry {
  _CacheEntry(this.data, this.at);
  final dynamic data;
  final DateTime at;
}

/// A thin repository over SoundCloud's public v2 API.
///
/// No account and no key of ours: the api calls need a `client_id`, which the
/// web player publishes. It rotates, so it is discovered from soundcloud.com
/// when the baked-in one stops working.
class SoundCloudApi {
  static const String _base = 'https://api-v2.soundcloud.com';
  static const String _fallbackClientId = '7TU25ksePHAUljYcNwlDpH2HcSuW6ILQ';
  static const String _userAgent =
      'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36';

  final http.Client _client = http.Client();
  final Map<String, _CacheEntry> _cache = <String, _CacheEntry>{};
  String? _clientId;
  static const Duration _ttl = Duration(minutes: 10);

  Map<String, String> get _headers => <String, String>{
        'User-Agent': _userAgent,
        'Accept': 'application/json, text/plain, */*',
        'Accept-Language': 'en-US,en;q=0.9,ar;q=0.8',
      };

  Future<String> _cid({bool refresh = false}) async {
    if (refresh) _clientId = null;
    final String? existing = _clientId;
    if (existing != null && existing.isNotEmpty) return existing;
    try {
      final String? discovered = await _discoverClientId();
      if (discovered != null && discovered.isNotEmpty) {
        _clientId = discovered;
        return discovered;
      }
    } catch (_) {
      // fall through to the baked-in id
    }
    _clientId ??= _fallbackClientId;
    return _clientId!;
  }

  Future<String?> _discoverClientId() async {
    final http.Response home = await _client
        .get(Uri.parse('https://soundcloud.com/'),
            headers: <String, String>{'User-Agent': _userAgent, 'Accept': 'text/html'})
        .timeout(const Duration(seconds: 15));
    if (home.statusCode != 200) return null;
    final Iterable<Match> assets = RegExp(r'https://a-v2\.sndcdn\.com/assets/[A-Za-z0-9\-_.]+\.js')
        .allMatches(home.body);
    final List<String> urls = assets.map((Match m) => m.group(0)!).toList();
    for (final String url in urls.reversed) {
      try {
        final http.Response res = await _client
            .get(Uri.parse(url), headers: <String, String>{'User-Agent': _userAgent})
            .timeout(const Duration(seconds: 15));
        if (res.statusCode != 200) continue;
        final Match? match = RegExp(r'client_id:"([a-zA-Z0-9]{32})"').firstMatch(res.body);
        if (match != null) return match.group(1);
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  Future<dynamic> _get(
    String path, {
    Map<String, String>? params,
    bool useCache = true,
  }) async {
    final String cacheKey = path +
        (params == null
            ? ''
            : '?' + (params.entries.map((MapEntry<String, String> e) => '${e.key}=${e.value}').join('&')));
    if (useCache) {
      final _CacheEntry? hit = _cache[cacheKey];
      if (hit != null && DateTime.now().difference(hit.at) < _ttl) return hit.data;
    }
    dynamic data;
    for (int attempt = 0; attempt < 2; attempt++) {
      final String cid = await _cid(refresh: attempt > 0);
      final Uri uri = Uri.parse('$_base$path')
          .replace(queryParameters: <String, String>{...?params, 'client_id': cid});
      final http.Response res =
          await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 20));
      if (res.statusCode == 401 && attempt == 0) {
        continue;
      }
      if (res.statusCode == 404) {
        throw ApiException('That is no longer on SoundCloud.');
      }
      if (res.statusCode != 200) {
        throw ApiException('SoundCloud answered ${res.statusCode}. Try again in a moment.');
      }
      data = jsonDecode(utf8.decode(res.bodyBytes));
      break;
    }
    if (data == null) {
      throw ApiException('SoundCloud is not answering right now.');
    }
    if (useCache) {
      if (_cache.length > 120) _cache.clear();
      _cache[cacheKey] = _CacheEntry(data, DateTime.now());
    }
    return data;
  }

  List<dynamic> _collection(dynamic data) {
    if (data is List) return data;
    if (data is Map) {
      final dynamic c = data['collection'];
      if (c is List) return c;
    }
    return const <dynamic>[];
  }

  List<Track> _tracks(dynamic data) {
    final List<Track> out = <Track>[];
    for (final dynamic item in _collection(data)) {
      if (item is! Map) continue;
      final dynamic nested = item['track'];
      final Map<String, dynamic> source =
          nested is Map ? Map<String, dynamic>.from(nested) : Map<String, dynamic>.from(item);
      if (source['id'] == null) continue;
      out.add(Track.fromJson(source));
    }
    return out;
  }

  Future<List<Track>> searchTracks(String query, {int limit = 30, int offset = 0}) async {
    final dynamic data = await _get('/search/tracks', params: <String, String>{
      'q': query,
      'limit': '$limit',
      'offset': '$offset',
    });
    return _tracks(data);
  }

  Future<List<Artist>> searchArtists(String query, {int limit = 10}) async {
    final dynamic data = await _get('/search/users', params: <String, String>{
      'q': query,
      'limit': '$limit',
    });
    return _collection(data)
        .whereType<Map>()
        .map((Map e) => Artist.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<Playlist>> searchPlaylists(String query, {int limit = 10}) async {
    final dynamic data = await _get('/search/playlists', params: <String, String>{
      'q': query,
      'limit': '$limit',
    });
    return _collection(data)
        .whereType<Map>()
        .map((Map e) => Playlist.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<SearchResults> search(String query) async {
    final Future<List<Track>> tracks = searchTracks(query, limit: 30);
    final Future<List<Artist>> artists = searchArtists(query, limit: 10);
    final Future<List<Playlist>> playlists = searchPlaylists(query, limit: 10);
    return SearchResults(
      tracks: await tracks,
      artists: await artists,
      playlists: await playlists,
    );
  }

  Future<List<Track>> charts({
    String genre = 'soundcloud:genres:all-music',
    int limit = 20,
  }) async {
    final dynamic data = await _get('/charts', params: <String, String>{
      'kind': 'trending',
      'genre': genre,
      'limit': '$limit',
    });
    return _tracks(data);
  }

  Future<Playlist> playlist(int id) async {
    final dynamic data = await _get('/playlists/$id');
    if (data is! Map) throw ApiException('That playlist is not available.');
    return Playlist.fromJson(Map<String, dynamic>.from(data));
  }

  Future<Artist> artist(int id) async {
    final dynamic data = await _get('/users/$id');
    if (data is! Map) throw ApiException('That artist is not available.');
    return Artist.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<Track>> artistTracks(int id, {int limit = 50}) async {
    final dynamic data = await _get('/users/$id/tracks', params: <String, String>{'limit': '$limit'});
    return _tracks(data);
  }

  Future<Track> track(int id) async {
    final dynamic data = await _get('/tracks/$id', useCache: false);
    if (data is! Map) throw ApiException('That track is not available.');
    return Track.fromJson(Map<String, dynamic>.from(data));
  }

  /// The play chain: track -> transcoding -> signed HLS url. The url expires
  /// after about half an hour, so it is resolved on every play, never cached.
  Future<String> streamUrl(int trackId) async {
    final Track fresh = await track(trackId);
    if (!fresh.streamable) {
      throw ApiException('The uploader does not allow this track to be streamed.');
    }
    final List<Transcoding> transcodings = fresh.transcodings;
    if (transcodings.isEmpty) {
      throw ApiException('This track has no playable stream.');
    }
    Transcoding? pick;
    for (final String preset in <String>['aac_160k', 'aac_96k', 'abr_sq', 'mp3_128']) {
      for (final Transcoding t in transcodings) {
        if (t.preset == preset) {
          pick = t;
          break;
        }
      }
      if (pick != null) break;
    }
    pick ??= transcodings.first;
    final String cid = await _cid();
    final Uri uri = Uri.parse(pick.url).replace(queryParameters: <String, String>{
      'client_id': cid,
      if (fresh.trackAuthorization != null) 'track_authorization': fresh.trackAuthorization!,
    });
    final http.Response res =
        await _client.get(uri, headers: _headers).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw ApiException('Could not get a stream for this track (${res.statusCode}).');
    }
    final dynamic body = jsonDecode(utf8.decode(res.bodyBytes));
    final String? url = body is Map ? body['url'] as String? : null;
    if (url == null || url.isEmpty) {
      throw ApiException('Could not get a stream for this track.');
    }
    return url;
  }

  void clearCache() => _cache.clear();
}
