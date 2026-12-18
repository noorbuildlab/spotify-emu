import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';

import 'app_scope.dart';
import 'audio/player_controller.dart';
import 'audio/player_handler.dart';
import 'data/library_store.dart';
import 'data/soundcloud_api.dart';
import 'screens/splash_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final SoundCloudApi api = SoundCloudApi();
  final LibraryStore library = LibraryStore();
  await library.load();

  final AppAudioHandler handler = await AudioService.init<AppAudioHandler>(
    builder: () => AppAudioHandler(api: api),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.seif.spotifyclone.channel',
      androidNotificationChannelName: 'Playback',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  final PlayerController player = PlayerController(handler);
  handler.autoplayNotifier.value = library.autoplay;
  library.addListener(() => handler.autoplayNotifier.value = library.autoplay);

  runApp(SpotifyCloneApp(api: api, library: library, player: player));
}

class SpotifyCloneApp extends StatelessWidget {
  const SpotifyCloneApp({
    super.key,
    required this.api,
    required this.library,
    required this.player,
  });

  final SoundCloudApi api;
  final LibraryStore library;
  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      api: api,
      library: library,
      player: player,
      child: MaterialApp(
        title: 'Spotify',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        // The catalogue and the person using it are Arabic-first, so the whole
        // layout runs right to left: rows mirror, the overflow menu sits on the
        // leading edge, and the transport reads right to left.
        builder: (BuildContext context, Widget? child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
