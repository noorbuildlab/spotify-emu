import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:spotifyclone/app_scope.dart';
import 'package:spotifyclone/main.dart' as app;
import 'package:spotifyclone/models.dart';
import 'package:spotifyclone/widgets/mini_player.dart';
import 'package:spotifyclone/widgets/track_tile.dart';

/// Drives the real app on an emulator: cold start, search in Arabic, play,
/// pause and resume, like, create a playlist and add the song to it.
void main() {
  final IntegrationTestWidgetsFlutterBinding binding =
      IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait(WidgetTester tester, double seconds) async {
    final int steps = (seconds * 10).round();
    for (int i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  AppScope scopeOf(WidgetTester tester) =>
      AppScope.of(tester.element(find.byType(Scaffold).first));

  testWidgets('cold start, search, play, library', (WidgetTester tester) async {
    await app.main();
    await wait(tester, 3);
    await binding.convertFlutterSurfaceToImage();
    await wait(tester, 1);
    await binding.takeScreenshot('01-first-run');

    // First run asks for a name.
    expect(find.text('What should we call you?'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Seif');
    await wait(tester, 1);
    await tester.tap(find.text('Continue'));
    await wait(tester, 9);
    await binding.takeScreenshot('02-home');
    expect(find.text('Your Library'), findsWidgets);

    // Search, in Arabic.
    await tester.tap(find.text('Search').last);
    await wait(tester, 2);
    await tester.enterText(find.byType(TextField).first, 'حمو المرشدي');
    await wait(tester, 7);
    await binding.takeScreenshot('03-search-results');
    expect(find.byType(TrackTile), findsWidgets,
        reason: 'search returned no rows for حمو المرشدي');

    // Play the first result.
    await tester.tap(find.byType(TrackTile).first);
    final AppScope scope = scopeOf(tester);
    bool playing = false;
    for (int i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      playing = scope.player.isPlaying;
      if (playing && scope.player.position > const Duration(seconds: 2)) break;
    }
    await binding.takeScreenshot('04-playing');
    expect(playing, isTrue, reason: 'the transport never started');
    expect(scope.player.position, greaterThan(const Duration(seconds: 1)),
        reason: 'the position never advanced, so no audio was decoded');

    // Full player.
    await tester.tap(find.byType(MiniPlayer));
    await wait(tester, 2);
    await binding.takeScreenshot('05-now-playing');
    expect(find.byIcon(Icons.pause), findsWidgets);

    // Pause, then resume.
    await tester.tap(find.byIcon(Icons.pause).first);
    await wait(tester, 2);
    expect(scope.player.isPlaying, isFalse, reason: 'pause did not stop playback');
    await binding.takeScreenshot('06-paused');
    await tester.tap(find.byIcon(Icons.play_arrow).first);
    await wait(tester, 3);
    expect(scope.player.isPlaying, isTrue, reason: 'resume did not restart playback');

    // Like it.
    final Track current = scope.player.current!;
    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await wait(tester, 2);
    expect(scope.library.isLiked(current.id), isTrue, reason: 'the like did not save');
    await binding.takeScreenshot('07-liked');

    // Back to the shell, then the library.
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
    await wait(tester, 2);
    await tester.tap(find.text('Your Library').last);
    await wait(tester, 2);
    await binding.takeScreenshot('08-library');
    expect(find.text('Liked Songs'), findsWidgets);

    // Create a playlist.
    await tester.tap(find.byIcon(Icons.add).first);
    await wait(tester, 2);
    await tester.enterText(find.byType(TextField).last, 'تجربة');
    await wait(tester, 1);
    await binding.takeScreenshot('09-new-playlist');
    await tester.tap(find.text('Create'));
    await wait(tester, 3);
    await binding.takeScreenshot('10-user-playlist');
    expect(scope.library.playlists.length, 1);

    // Back, then add the played track to that playlist from its menu.
    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await wait(tester, 2);
    await tester.tap(find.byIcon(Icons.more_vert).first);
    await wait(tester, 2);
    await binding.takeScreenshot('11-track-menu');
    await tester.tap(find.text('Add to playlist'));
    await wait(tester, 2);
    await binding.takeScreenshot('12-choose-playlist');
    await tester.tap(find.text('تجربة').last);
    await wait(tester, 2);
    expect(scope.library.playlists.first.tracks.length, 1,
        reason: 'the track was not added to the playlist');
    await binding.takeScreenshot('13-added-to-playlist');

    // The queue screen.
    await tester.tap(find.byType(MiniPlayer));
    await wait(tester, 2);
    await tester.tap(find.byIcon(Icons.queue_music).first);
    await wait(tester, 2);
    await binding.takeScreenshot('14-queue');
  });
}
