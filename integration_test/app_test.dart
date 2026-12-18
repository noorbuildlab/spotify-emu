import 'package:cassette_ui/cassette_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:spotifyclone/app_scope.dart';
import 'package:spotifyclone/main.dart' as app;

/// Drives the «كاسيت» app on an emulator: cold start, an Arabic search, a real
/// row played through the hidden YouTube embed, long enough that a preview
/// could not pass for the whole song, then the sleep timer stopping it.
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

  testWidgets('embed playback, past 0:35, then the sleep timer stops it',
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

    // Search, in Arabic, on the real catalogue.
    await tester.tap(find.text('بحث').last);
    await wait(tester, 3);
    await tester.enterText(find.byType(TextField).first, 'حمو المرشدي');
    await wait(tester, 11);
    await binding.takeScreenshot('03-search-results');
    expect(find.byType(IdTrackRow), findsWidgets,
        reason: 'the Arabic search returned no rows');

    final AppScope scope = scopeOf(tester);
    await tester.tap(find.byType(IdTrackRow).first);
    await wait(tester, 14);
    debugPrint('E2E playing=${scope.player.isPlaying} '
        'title="${scope.player.current?.title}" '
        'pos=${scope.player.position.inSeconds}s');

    for (int i = 0; i < 90; i++) {
      if (scope.player.position > const Duration(seconds: 36)) break;
      await wait(tester, 1);
    }
    final int position = scope.player.position.inSeconds;
    debugPrint('E2E position=${position}s playing=${scope.player.isPlaying}');
    await binding.takeScreenshot('04-playing-past-35s');
    expect(position, greaterThan(30),
        reason: 'playback did not pass 0:35');

    // The sleep timer has to stop real audio.
    scope.player.setSleepTimer(const Duration(seconds: 20));
    await wait(tester, 30);
    debugPrint('E2E sleep stopped=${!scope.player.isPlaying} '
        'pos=${scope.player.position.inSeconds}s');
    await binding.takeScreenshot('05-after-sleep-timer');
    expect(scope.player.isPlaying, isFalse,
        reason: 'the sleep timer did not stop playback');
  });
}
