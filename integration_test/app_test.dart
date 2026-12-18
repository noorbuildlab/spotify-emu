import 'package:cassette_ui/cassette_ui.dart';
import 'package:flutter/material.dart';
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
    await binding.takeScreenshot('04-play-attempt');

    // A refusal must leave the app usable.
    if (firstOutcome != 'played') {
      await tester.enterText(find.byType(TextField).first, 'عمرو دياب');
      await wait(tester, 9);
      await binding.takeScreenshot('05-search-after-refusal');
      expect(find.byType(IdTrackRow), findsWidgets,
          reason: 'the app stopped returning rows after a refusal');
    }

    // The player, on whatever is current.
    await tester.tap(find.byType(IdMiniPlayer));
    await wait(tester, 3);
    await binding.takeScreenshot('06-player');
    // The player closes with the identity's own chevron, so pop the route
    // directly instead of hunting for a platform back button.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await wait(tester, 2);

    // The library.
    await tester.tap(find.text('مكتبتي').last);
    await wait(tester, 3);
    await binding.takeScreenshot('07-library');
    expect(find.text('أغاني معجبة'), findsWidgets);
  });
}
