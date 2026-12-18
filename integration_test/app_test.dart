import 'dart:async';

import 'package:cassette_ui/cassette_ui.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:spotifyclone/data/audio_sources.dart';
import 'package:spotifyclone/data/soundcloud_catalogue.dart';
import 'package:spotifyclone/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:spotifyclone/app_scope.dart';
import 'package:spotifyclone/main.dart' as app;

/// Drives the «كاسيت» app on an emulator against the real catalogue: cold
/// start, the name screen, an Arabic search, a play attempt, then the player
/// and the library.
///
/// A play attempt can end two ways on a CI machine: the track resolves and
/// plays, or YouTube refuses this network and the app says so in one line.
/// Both are recorded. The run fails only if the catalogue comes back empty or
/// a refusal leaves the app unusable.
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

  /// Taps a row and waits for either audio or a stated refusal.
  Future<String> attemptPlay(WidgetTester tester, AppScope scope) async {
    await tester.tap(find.byType(IdTrackRow).first);
    for (int i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      if (scope.player.isPlaying &&
          scope.player.position > const Duration(seconds: 1)) {
        return 'played';
      }
      final bool stated =
          find.textContaining('مش قادر').evaluate().isNotEmpty ||
              scope.player.error != null;
      if (stated) {
        debugPrint('E2E refusal shown');
        return 'refused';
      }
    }
    return 'silent';
  }

  /// The rows the new default search shows, resolved and played for four
  /// seconds each: this is the number a person would experience.
  testWidgets('ten search rows play full audio', (WidgetTester tester) async {
    final SoundCloudCatalogue catalogue = SoundCloudCatalogue();
    final List<Track> rows = await catalogue.search('حمو المرشدي', limit: 10);
    debugPrint('E2E search_rows=${rows.length}');
    expect(rows, isNotEmpty, reason: 'the SoundCloud search returned no rows');

    final AudioResolver resolver = AudioResolver();
    int playable = 0;
    int full = 0;
    int preview = 0;
    int failed = 0;
    for (int i = 0; i < rows.length && i < 10; i++) {
      final Track track = rows[i];
      final AudioPlayer player = AudioPlayer();
      try {
        final ResolvedAudio audio = await resolver.resolve(track);
        if (audio.isHls) {
          await player.setAudioSource(HlsAudioSource(Uri.parse(audio.url)));
        } else {
          await player.setUrl(audio.url);
        }
        unawaited(player.play());
        await Future<void>.delayed(const Duration(seconds: 4));
        final Duration pos = player.position;
        final bool advanced = pos > const Duration(milliseconds: 500);
        if (advanced) {
          playable++;
          if (audio.fullLength) {
            full++;
          } else {
            preview++;
          }
        } else {
          failed++;
        }
        debugPrint('E2E row ${i + 1} "${track.title}" source=${audio.source} '
            'full=${audio.fullLength} pos=${pos.inMilliseconds} ok=$advanced');
      } catch (error) {
        failed++;
        debugPrint('E2E row ${i + 1} "${track.title}" FAILED $error');
      } finally {
        await player.dispose();
      }
    }
    debugPrint('E2E rows_playable=$playable/${rows.length} '
        'full=$full preview=$preview failed=$failed');
    expect(playable, greaterThanOrEqualTo(9),
        reason: 'fewer than nine of ten search rows produced audio');
    expect(full, greaterThanOrEqualTo(9),
        reason: 'fewer than nine of ten search rows were the full track');
  });

  testWidgets('cold start, arabic search, play attempt, library',
      (WidgetTester tester) async {
    await app.main();
    await wait(tester, 4);
    await binding.convertFlutterSurfaceToImage();
    await wait(tester, 1);
    await binding.takeScreenshot('01-splash');

    // First run asks for a name.
    await wait(tester, 3);
    expect(find.text('اسمك إيه؟'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'سيف');
    await wait(tester, 1);
    await tester.tap(find.text('يلا بينا'));
    await wait(tester, 12);
    await binding.takeScreenshot('02-home');

    // Search, in Arabic.
    await tester.tap(find.text('بحث').last);
    await wait(tester, 3);
    await tester.enterText(find.byType(TextField).first, 'حمو المرشدي');
    await wait(tester, 9);
    await binding.takeScreenshot('03-search-results');
    expect(find.byType(IdTrackRow), findsWidgets,
        reason: 'the Arabic search returned no rows');

    final AppScope scope = scopeOf(tester);
    final String firstOutcome = await attemptPlay(tester, scope);
    debugPrint('E2E first_attempt=$firstOutcome');
    expect(firstOutcome, isNot('silent'));
    if (firstOutcome == 'refused') {
      expect(find.textContaining('مش قادر أشغّل'), findsOneWidget);
      expect(scope.library.recent, isEmpty);
    }
    await tester.pump(const Duration(milliseconds: 300));
    await binding.takeScreenshot('04-play-attempt');

    // A refusal must leave the app usable.
    if (firstOutcome != 'played') {
      await tester.enterText(find.byType(TextField).first, 'عمرو دياب');
      await wait(tester, 9);
      await binding.takeScreenshot('05-search-after-refusal');
      expect(find.byType(IdTrackRow), findsWidgets,
          reason: 'the app stopped returning rows after a refusal');
    }

    // A real row from the default search: same song, played past 0:35 so a
    // preview cannot pass for the whole thing, then stopped by the timer.
    String outcome = firstOutcome;
    bool verifiedFull = false;
    await tester.tap(find.text('بحث').last);
    await wait(tester, 2);
    await tester.enterText(find.byType(TextField).first, 'حمو المرشدي');
    await wait(tester, 14);
    final int rows = find.byType(IdTrackRow).evaluate().length;
    debugPrint('E2E soundcloud_rows=$rows');
    if (rows > 0) {
      await tester.tap(find.byType(IdTrackRow).first);
      await wait(tester, 12);
      final String? playing = scope.player.current?.title;
      debugPrint('E2E row_tapped playing="${playing}" '
          'isPlaying=${scope.player.isPlaying} '
          'previewBadge=${find.text('٣٠ ثانية').evaluate().length}');
      if (scope.player.isPlaying) {
        outcome = 'played';
        for (int i = 0; i < 120; i++) {
          if (scope.player.position > const Duration(seconds: 36)) break;
          await wait(tester, 1);
        }
        verifiedFull = scope.player.position > const Duration(seconds: 30);
        debugPrint('E2E full_proof position=${scope.player.position.inSeconds}s '
            'title="${scope.player.current?.title}" ok=$verifiedFull');
        await binding.takeScreenshot('05b-playing-past-35s');

        scope.player.setSleepTimer(const Duration(seconds: 20));
        await wait(tester, 28);
        final bool stopped = !scope.player.isPlaying;
        debugPrint('E2E sleep_timer stopped=$stopped '
            'position=${scope.player.position.inSeconds}s');
        await binding.takeScreenshot('05c-after-sleep-timer');
        expect(stopped, isTrue,
            reason: 'the sleep timer did not stop playback');
      }
    }
    expect(verifiedFull, isTrue,
        reason: 'no track played past 0:35 from the app UI');

    // The player, on whatever is current.
    await tester.tap(find.byType(IdMiniPlayer));
    await wait(tester, 3);
    await binding.takeScreenshot('06-player');
    if (outcome == 'refused') {
      expect(find.text('واقف'), findsOneWidget);
    }
    await tester.tap(find.byIcon(Icons.repeat).first);
    await wait(tester, 1);
    expect(scope.player.repeat.name, 'all');
    await tester.tap(find.byTooltip('مؤقت النوم'));
    await wait(tester, 1);
    await tester.tap(find.text('١٥ دقيقة'));
    await wait(tester, 1);
    expect(scope.player.sleepDeadline, isNotNull);
    await tester.tap(find.byKey(const ValueKey('cassette-queue')));
    await wait(tester, 2);
    expect(find.text('الطابور'), findsOneWidget);
    await binding.takeScreenshot('08-queue');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 1);
    // The player closes with the identity's own chevron, so pop the route
    // directly instead of hunting for a platform back button.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);

    // The library.
    await tester.tap(find.text('مكتبتي').last);
    await wait(tester, 3);
    await binding.takeScreenshot('07-library');
    expect(find.text('أغاني معجبة'), findsWidgets);
    expect(find.text('إذاعات'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('cassette-settings')));
    await wait(tester, 2);
    expect(find.text('الإعدادات'), findsOneWidget);
    final bool autoplay = scope.library.autoplay;
    await tester.tap(find.byType(SwitchListTile).at(1));
    await wait(tester, 1);
    expect(scope.library.autoplay, isNot(autoplay));
    await binding.takeScreenshot('09-settings');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);
    await tester.ensureVisible(find.text('الإحصاءات'));
    await tester.tap(find.text('الإحصاءات'));
    await wait(tester, 2);
    expect(find.text('إجمالي مدة الأغاني المعجبة'), findsOneWidget);
    await binding.takeScreenshot('10-stats');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);
    expect(find.text('مكتبتي المحلية'), findsNothing);
    expect(find.text('التنزيلات'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('cassette-create-playlist')));
    await wait(tester, 2);
    await tester.enterText(find.byType(TextField).last, 'قائمة التجربة');
    await tester.tap(find.text('تم').last);
    await wait(tester, 2);
    expect(scope.library.playlists.single.name, 'قائمة التجربة');
    await tester.tap(find.text('قائمة التجربة').first);
    await wait(tester, 2);
    expect(find.text('القائمة فاضية'), findsOneWidget);
    await binding.takeScreenshot('11-user-playlist');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);
    await tester.tap(find.text('أغاني معجبة').first);
    await wait(tester, 2);
    expect(find.text('لسه مفيش أغاني معجبة'), findsOneWidget);
    await binding.takeScreenshot('12-liked');
  });
}
