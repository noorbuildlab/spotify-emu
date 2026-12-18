import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';

/// A playlist the user made on the device. SoundCloud sets are read-only and
/// live on the server; these are local.
class UserPlaylist {
  UserPlaylist({
    required this.id,
    required this.name,
    List<Track>? tracks,
    DateTime? createdAt,
  })  : tracks = tracks ?? <Track>[],
        createdAt = createdAt ?? DateTime.now();

  final String id;
  String name;
  final List<Track> tracks;
  final DateTime createdAt;

  String? artworkSmall() {
    for (final Track t in tracks) {
      final String? art = t.artworkSmall();
      if (art != null) return art;
    }
    return null;
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'tracks': tracks.map((Track t) => t.toJson()).toList(),
      };

  factory UserPlaylist.fromJson(Map<String, dynamic> json) {
    final List<Track> tracks = <Track>[];
    final dynamic raw = json['tracks'];
    if (raw is List) {
      for (final dynamic item in raw) {
        if (item is Map) {
          tracks.add(Track.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    return UserPlaylist(
      id: (json['id'] ?? '') as String,
      name: ((json['name'] ?? '') as String).isEmpty ? 'My playlist' : json['name'] as String,
      tracks: tracks,
      createdAt: DateTime.tryParse((json['createdAt'] ?? '') as String) ?? DateTime.now(),
    );
  }
}

/// Everything the app keeps on the device: the display name, liked songs,
/// the user's playlists, recently played, and settings.
class LibraryStore extends ChangeNotifier {
  static const String _kName = 'display_name';
  static const String _kLiked = 'liked_tracks';
  static const String _kPlaylists = 'user_playlists';
  static const String _kRecent = 'recent_tracks';
  static const String _kBg = 'settings_background_playback';
  static const String _kSaver = 'settings_data_saver';
  static const String _kAutoplay = 'settings_autoplay';

  SharedPreferences? _prefs;

  String displayName = '';
  final List<Track> liked = <Track>[];
  final List<UserPlaylist> playlists = <UserPlaylist>[];
  final List<Track> recent = <Track>[];
  bool backgroundPlayback = true;
  bool dataSaver = false;
  bool autoplay = true;
  bool loaded = false;

  bool get hasName => displayName.trim().isNotEmpty;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final SharedPreferences p = _prefs!;
    displayName = p.getString(_kName) ?? '';
    backgroundPlayback = p.getBool(_kBg) ?? true;
    dataSaver = p.getBool(_kSaver) ?? false;
    autoplay = p.getBool(_kAutoplay) ?? true;
    liked
      ..clear()
      ..addAll(_decodeTracks(p.getString(_kLiked)));
    recent
      ..clear()
      ..addAll(_decodeTracks(p.getString(_kRecent)));
    playlists
      ..clear()
      ..addAll(_decodePlaylists(p.getString(_kPlaylists)));
    kDataSaver = dataSaver;
    loaded = true;
    notifyListeners();
  }

  List<Track> _decodeTracks(String? raw) {
    if (raw == null || raw.isEmpty) return <Track>[];
    try {
      final dynamic data = jsonDecode(raw);
      if (data is! List) return <Track>[];
      final List<Track> out = <Track>[];
      for (final dynamic item in data) {
        if (item is Map) out.add(Track.fromJson(Map<String, dynamic>.from(item)));
      }
      return out;
    } catch (_) {
      return <Track>[];
    }
  }

  List<UserPlaylist> _decodePlaylists(String? raw) {
    if (raw == null || raw.isEmpty) return <UserPlaylist>[];
    try {
      final dynamic data = jsonDecode(raw);
      if (data is! List) return <UserPlaylist>[];
      final List<UserPlaylist> out = <UserPlaylist>[];
      for (final dynamic item in data) {
        if (item is Map) out.add(UserPlaylist.fromJson(Map<String, dynamic>.from(item)));
      }
      return out;
    } catch (_) {
      return <UserPlaylist>[];
    }
  }

  Future<void> _saveLiked() async {
    await _prefs?.setString(
        _kLiked, jsonEncode(liked.map((Track t) => t.toJson()).toList()));
  }

  Future<void> _saveRecent() async {
    await _prefs?.setString(
        _kRecent, jsonEncode(recent.map((Track t) => t.toJson()).toList()));
  }

  Future<void> _savePlaylists() async {
    await _prefs?.setString(_kPlaylists,
        jsonEncode(playlists.map((UserPlaylist p) => p.toJson()).toList()));
  }

  Future<void> setDisplayName(String name) async {
    displayName = name.trim();
    await _prefs?.setString(_kName, displayName);
    notifyListeners();
  }

  Future<void> setBackgroundPlayback(bool value) async {
    backgroundPlayback = value;
    await _prefs?.setBool(_kBg, value);
    notifyListeners();
  }

  Future<void> setDataSaver(bool value) async {
    dataSaver = value;
    kDataSaver = value;
    await _prefs?.setBool(_kSaver, value);
    notifyListeners();
  }

  Future<void> setAutoplay(bool value) async {
    autoplay = value;
    await _prefs?.setBool(_kAutoplay, value);
    notifyListeners();
  }

  bool isLiked(int trackId) => liked.any((Track t) => t.id == trackId);

  Future<bool> toggleLike(Track track) async {
    final int at = liked.indexWhere((Track t) => t.id == track.id);
    final bool nowLiked;
    if (at >= 0) {
      liked.removeAt(at);
      nowLiked = false;
    } else {
      liked.insert(0, track);
      nowLiked = true;
    }
    await _saveLiked();
    notifyListeners();
    return nowLiked;
  }

  Future<void> addRecent(Track track) async {
    recent.removeWhere((Track t) => t.id == track.id);
    recent.insert(0, track);
    if (recent.length > 30) recent.removeRange(30, recent.length);
    await _saveRecent();
    notifyListeners();
  }

  UserPlaylist? playlistById(String id) {
    for (final UserPlaylist p in playlists) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<UserPlaylist> createPlaylist(String name) async {
    final UserPlaylist p = UserPlaylist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name.trim().isEmpty ? 'My playlist' : name.trim(),
    );
    playlists.insert(0, p);
    await _savePlaylists();
    notifyListeners();
    return p;
  }

  Future<void> renamePlaylist(String id, String name) async {
    final UserPlaylist? p = playlistById(id);
    if (p == null) return;
    p.name = name.trim().isEmpty ? p.name : name.trim();
    await _savePlaylists();
    notifyListeners();
  }

  Future<void> deletePlaylist(String id) async {
    playlists.removeWhere((UserPlaylist p) => p.id == id);
    await _savePlaylists();
    notifyListeners();
  }

  Future<bool> addTrackToPlaylist(String playlistId, Track track) async {
    final UserPlaylist? p = playlistById(playlistId);
    if (p == null) return false;
    if (p.tracks.any((Track t) => t.id == track.id)) return false;
    p.tracks.add(track);
    await _savePlaylists();
    notifyListeners();
    return true;
  }

  Future<void> removeTrackFromPlaylist(String playlistId, int trackId) async {
    final UserPlaylist? p = playlistById(playlistId);
    if (p == null) return;
    p.tracks.removeWhere((Track t) => t.id == trackId);
    await _savePlaylists();
    notifyListeners();
  }

  Future<void> resetLibrary() async {
    liked.clear();
    recent.clear();
    playlists.clear();
    displayName = '';
    await _saveLiked();
    await _saveRecent();
    await _savePlaylists();
    await _prefs?.remove(_kName);
    notifyListeners();
  }
}
