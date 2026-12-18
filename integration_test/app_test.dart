import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:spotifyclone/app_scope.dart';
import 'package:spotifyclone/main.dart' as app;
import 'package:spotifyclone/models.dart';
import 'package:spotifyclone/widgets/mini_player.dart';
import 'package:spotifyclone/widgets/track_tile.dart';

/// Drives the real app on an emulator against the YouTube Music catalogue:
/// cold start, an Arabic search, a play attempt, then the library, playlists
/// and queue.
///
/// A play attempt can legitimately end two ways on a CI machine: the track
/// resolves and plays, or YouTube refuses this network and the app says so in
/// one line. Both are recorded; the run fails only if the catalogue comes back
/// empty, or if a refusal leaves the app unusable.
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

  /// Taps a row and waits for either audio or a stated refusal. Exactly one
  /// screenshot is taken per step: two takeScreenshot calls back to back deadlock
  /// the driver on Android, which is what hung the 6:42 run.
  Future<String> attemptPlay(WidgetTester tester, AppScope scope) async {
    await tester.tap(find.byType(TrackTile).first);
    for (int i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      if (scope.player.isPlaying &&
          scope.player.position > const Duration(seconds: 1)) {
        return 'played';
      }
      final bool stated = find.textContaining('مش قادر').evaluate().isNotEmpty ||
          scope.player.error != null;
      if (stated) {
        debugPrint('E2E refusal shown');
        return 'refused';
      }
    }
    return 'silent';
  }

  testWidgets('cold start, arabic search, play attempt, library',
      (WidgetTester tester) async {
    await app.main();
    await wait(tester, 3);
    await binding.convertFlutterSurfaceToImage();
    await wait(tester, 1);
    await binding.takeScreenshot('01-first-run');

    expect(find.text('What should we call you?'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Seif');
    await wait(tester, 1);
    await tester.tap(find.text('Continue'));
    await wait(tester, 10);
    await binding.takeScreenshot('02-home');
    expect(find.text('Your Library'), findsWidgets);

    // Search, in Arabic, the way he will.
    await tester.tap(find.text('Search').last);
    await wait(tester, 2);
    await tester.enterText(find.byType(TextField).first, 'حمو المرشدي');
    await wait(tester, 8);
    await binding.takeScreenshot('03-search-results');
    expect(find.byType(TrackTile), findsWidgets,
        reason: 'the Arabic search returned no rows');

    final AppScope scope = scopeOf(tester);

    // First attempt: his music.
    final String firstOutcome = await attemptPlay(tester, scope);
    debugPrint('E2E first_attempt=$firstOutcome');
    // Straight to the capture: the snackbar lives two seconds, and the grab
    // itself costs about one on this emulator.
    await binding.takeScreenshot('04-play-attempt');

    // A refusal must leave the app usable: search again, same query.
    if (firstOutcome != 'played') {
      await tester.enterText(find.byType(TextField).first, 'عمرو دياب');
      await wait(tester, 8);
      await binding.takeScreenshot('05-search-after-refusal');
      expect(find.byType(TrackTile), findsWidgets,
          reason: 'the app stopped returning rows after a refusal');

      // And the player path itself, on a video a CI network usually serves.
      await tester.enterText(find.byType(TextField).first, 'never gonna give you up');
      await wait(tester, 8);
      final String controlOutcome = await attemptPlay(tester, scope);
      debugPrint('E2E control_attempt=$controlOutcome');
      await tester.pump(const Duration(milliseconds: 300));
      await binding.takeScreenshot('06-control-attempt');
      if (controlOutcome == 'played') {
        await tester.tap(find.byType(MiniPlayer));
        await wait(tester, 2);
        await binding.takeScreenshot('07-control-playing');
        await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
        await wait(tester, 2);
      }
    } else {
      await tester.tap(find.byType(MiniPlayer));
      await wait(tester, 2);
      await binding.takeScreenshot('05-now-playing');
      await tester.tap(find.byIcon(Icons.pause).first);
      await wait(tester, 2);
      await tester.tap(find.byIcon(Icons.play_arrow).first);
      await wait(tester, 2);
      await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
      await wait(tester, 2);
    }

    // The library and playlists do not depend on the network.
    final Track? current = scope.player.current;
    if (current != null) {
      await tester.tap(find.byType(MiniPlayer));
      await wait(tester, 2);
      await binding.takeScreenshot('07-now-playing');
      await tester.tap(find.byIcon(Icons.favorite_border).first);
      await wait(tester, 2);
      expect(scope.library.isLiked(current.id), isTrue,
          reason: 'the like did not save');
      await binding.takeScreenshot('08-liked');
      await tester.tap(find.byIcon(Icons.keyboard_arrow_down));
      await wait(tester, 2);
    }

    await tester.tap(find.text('Your Library').last);
    await wait(tester, 2);
    await binding.takeScreenshot('09-library');
    expect(find.text('Liked Songs'), findsWidgets);

    await tester.tap(find.byIcon(Icons.add).first);
    await wait(tester, 2);
    await tester.enterText(find.byType(TextField).last, 'تجربة');
    await wait(tester, 1);
    await tester.tap(find.text('Create'));
    await wait(tester, 3);
    await binding.takeScreenshot('10-user-playlist');
    expect(scope.library.playlists.length, 1);

    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await wait(tester, 2);
    await binding.takeScreenshot('11-back-to-library');
  });
}
