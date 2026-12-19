import 'package:cassette_ui/cassette_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:spotifyclone/app_scope.dart';
import 'package:spotifyclone/main.dart' as app;

/// Drives «كاسيت» at the phone's own size. The hidden YouTube embed is checked
/// with tracks that are certainly playable on this network (English ones), each
/// past 0:30, then the sleep timer, then every screen.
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

  Future<void> search(WidgetTester tester, String query) async {
    await tester.tap(find.text('بحث').last);
    await wait(tester, 2);
    await tester.enterText(find.byType(TextField).first, query);
    await wait(tester, 10);
  }

  Future<int> playAndWait(WidgetTester tester, AppScope scope) async {
    await tester.tap(find.byType(IdTrackRow).first);
    await wait(tester, 6);
    for (int i = 0; i < 70; i++) {
      if (scope.player.position > const Duration(seconds: 31)) break;
      await wait(tester, 1);
    }
    return scope.player.position.inSeconds;
  }

  testWidgets('three tracks past 0:30, sleep timer, and every screen',
      (WidgetTester tester) async {
    await app.main();
    await wait(tester, 4);
    await binding.convertFlutterSurfaceToImage();
    await wait(tester, 1);
    await binding.takeScreenshot('01-splash');

    await wait(tester, 3);
    expect(find.text('اسمك إيه؟'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'سيف');
    await wait(tester, 1);
    await tester.tap(find.text('يلا بينا'));
    await wait(tester, 12);
    await binding.takeScreenshot('02-home');

    // The real Arabic catalogue still has to search and list.
    await search(tester, 'حمو المرشدي');
    await binding.takeScreenshot('03-search-results');
    expect(find.byType(IdTrackRow), findsWidgets,
        reason: 'the Arabic search returned no rows');

    final AppScope scope = scopeOf(tester);

    // Track one.
    await search(tester, 'Rick Astley');
    int position = await playAndWait(tester, scope);
    debugPrint('E2E track1 pos=${position}s playing=${scope.player.isPlaying} '
        'title="${scope.player.current?.title}"');
    await binding.takeScreenshot('04-playing-past-35s');
    expect(position, greaterThan(30), reason: 'track one did not pass 0:31');

    // Track two.
    await search(tester, 'Queen Bohemian Rhapsody');
    position = await playAndWait(tester, scope);
    debugPrint('E2E track2 pos=${position}s playing=${scope.player.isPlaying} '
        'title="${scope.player.current?.title}"');
    await binding.takeScreenshot('05-second-track');
    expect(position, greaterThan(30), reason: 'track two did not pass 0:31');

    // Track three.
    await search(tester, 'The Weeknd Blinding Lights');
    position = await playAndWait(tester, scope);
    debugPrint('E2E track3 pos=${position}s playing=${scope.player.isPlaying} '
        'title="${scope.player.current?.title}"');
    await binding.takeScreenshot('06-third-track');
    expect(position, greaterThan(30), reason: 'track three did not pass 0:31');

    // The sleep timer has to stop real audio.
    scope.player.setSleepTimer(const Duration(seconds: 20));
    await wait(tester, 30);
    debugPrint('E2E sleep stopped=${!scope.player.isPlaying} '
        'pos=${scope.player.position.inSeconds}s');
    await binding.takeScreenshot('07-after-sleep-timer');
    expect(scope.player.isPlaying, isFalse,
        reason: 'the sleep timer did not stop playback');

    // The player screen.
    await tester.tap(find.byType(IdMiniPlayer));
    await wait(tester, 3);
    await binding.takeScreenshot('08-player');
    await tester.tap(find.byKey(const ValueKey('cassette-queue')));
    await wait(tester, 2);
    await binding.takeScreenshot('09-queue');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 1);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);

    // The library.
    await tester.tap(find.text('مكتبتي').last);
    await wait(tester, 3);
    await binding.takeScreenshot('10-library');
    expect(find.text('أغاني معجبة'), findsWidgets);
    expect(find.text('إذاعات'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('cassette-settings')));
    await wait(tester, 2);
    expect(find.text('الإعدادات'), findsOneWidget);
    await binding.takeScreenshot('11-settings');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);

    await tester.ensureVisible(find.text('الإحصاءات'));
    await tester.tap(find.text('الإحصاءات'));
    await wait(tester, 2);
    await binding.takeScreenshot('12-stats');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);

    await tester.tap(find.text('أغاني معجبة').first);
    await wait(tester, 2);
    await binding.takeScreenshot('13-liked');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);

    await tester.tap(find.byKey(const ValueKey('cassette-create-playlist')));
    await wait(tester, 2);
    await tester.enterText(find.byType(TextField).last, 'قائمة التجربة');
    await tester.tap(find.text('تم').last);
    await wait(tester, 2);
    await tester.tap(find.text('قائمة التجربة').first);
    await wait(tester, 2);
    await binding.takeScreenshot('14-user-playlist');
  });
}
