# Spotify (Android)

A Spotify-style music player for Android, built in Flutter. Dark `#121212`
surfaces, `#1DB954` green, the same layout language: Home / Search / Your
Library, a mini player docked above the bottom navigation, and a full player
that slides up from it.

The catalogue and the audio come from SoundCloud's public API. There is no
account to make, no key of ours and no server: the app talks to
`api-v2.soundcloud.com` directly and streams HLS audio through ExoPlayer.

## What it does

- Home: time-of-day greeting, quick picks, recently played, trending, Arabic,
  Arabic playlists, Hip-Hop, Electronic rows.
- Search: live search (debounced) across songs, artists and playlists, plus a
  browse grid of genres.
- Your Library: liked songs, your own playlists (create, rename, delete, add and
  remove tracks) and recently played. Everything persists on the device.
- Playlist and artist pages with play / shuffle.
- Full player: artwork, scrubber with elapsed and remaining time, transport,
  shuffle, repeat (off / all / one), like, queue and share.
- Queue: jump to any track, remove one.
- Background playback with lock screen and notification controls
  (`audio_service` + `just_audio`), and autoplay that keeps the music going
  with tracks from the same artist when the queue runs out.
- Every screen has empty, loading (skeletons) and error states, and a cold
  start with no network shows the error state instead of crashing.

## Build

```bash
flutter pub get
flutter build apk --release
```

CI builds it on every push to `main` and publishes the APK to a GitHub
release (`.github/workflows/build.yml`, Flutter 3.24.5, JDK 17).

## Layout

```
lib/
  main.dart                 app entry, audio service init
  app_scope.dart            the three services, provided to the tree
  models.dart               Track / Artist / Playlist over SoundCloud JSON
  theme.dart                colours, spacing, theme
  data/soundcloud_api.dart  repository: search, charts, playlists, artists, streams
  data/library_store.dart   likes, playlists, recently played, settings
  audio/player_handler.dart queue and playback, media session
  audio/player_controller.dart  the object the UI listens to
  screens/                  splash, onboarding, shell, home, search, library,
                            playlist, artist, liked, user playlist, now playing,
                            queue, settings
  widgets/                  artwork, skeletons, cards, tiles, sheets, mini player
```

## Music

Catalogue and streams belong to SoundCloud and to the uploaders. Nothing is
downloaded; everything is streamed.
