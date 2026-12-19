import 'package:cassette_ui/cassette_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:spotifyclone/app_scope.dart';
import 'package:spotifyclone/main.dart' as app;

/// Drives «كاسيت» at the phone's own size. The player is now on screen, so the
/// test proves that tapping a row opens it and that the position really moves,
/// then walks the screens. Frames are taken separately with device screenshots
/// so the platform player is in them.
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

  testWidgets('the on screen player plays, the sleep timer stops it, screens',
      (WidgetTester tester) async {
    await app.main();
    await wait(tester, 4);
    await wait(tester, 3);
    expect(find.text('اسمك إيه؟'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'سيف');
    await wait(tester, 1);
    await tester.tap(find.text('يلا بينا'));
    await wait(tester, 12);

    final AppScope scope = scopeOf(tester);

    // The real Arabic catalogue still has to search and list.
    await search(tester, 'حمو المرشدي');
    expect(find.byType(IdTrackRow), findsWidgets,
        reason: 'the Arabic search returned no rows');

    // A track that is certainly playable on this network.
    await search(tester, 'Rick Astley');
    await tester.tap(find.byType(IdTrackRow).first);
    await wait(tester, 8);
    debugPrint('E2E player open: '
        'title="${scope.player.current?.title}" '
        'playerScreen=${find.byType(Scaffold).evaluate().length}');

    int position = 0;
    for (int i = 0; i < 70; i++) {
      if (scope.player.position > const Duration(seconds: 31)) break;
      await wait(tester, 1);
    }
    position = scope.player.position.inSeconds;
    debugPrint('E2E track1 pos=${position}s playing=${scope.player.isPlaying} '
        'title="${scope.player.current?.title}"');
    expect(position, greaterThan(30),
        reason: 'the on screen player did not pass 0:31');

    // The sleep timer has to stop real audio.
    scope.player.setSleepTimer(const Duration(seconds: 20));
    await wait(tester, 30);
    debugPrint('E2E sleep stopped=${!scope.player.isPlaying} '
        'pos=${scope.player.position.inSeconds}s');
    expect(scope.player.isPlaying, isFalse,
        reason: 'the sleep timer did not stop playback');

    // Back to the shell, then every screen.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 3);
    expect(find.byType(IdMiniPlayer), findsWidgets);

    await tester.tap(find.text('مكتبتي').last);
    await wait(tester, 3);
    expect(find.text('أغاني معجبة'), findsWidgets);
    expect(find.text('إذاعات'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('cassette-settings')));
    await wait(tester, 2);
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('شغل في الخلفية'), findsNothing);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);

    await tester.ensureVisible(find.text('الإحصاءات'));
    await tester.tap(find.text('الإحصاءات'));
    await wait(tester, 2);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);

    await tester.tap(find.text('أغاني معجبة').first);
    await wait(tester, 2);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);

    await tester.tap(find.byKey(const ValueKey('cassette-create-playlist')));
    await wait(tester, 2);
    await tester.enterText(find.byType(TextField).last, 'قائمة التجربة');
    await tester.tap(find.text('تم').last);
    await wait(tester, 2);
    await tester.tap(find.text('قائمة التجربة').first);
    await wait(tester, 2);
    debugPrint('E2E screens ok');
  });
}
