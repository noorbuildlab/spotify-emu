import 'dart:typed_data';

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

    // The player, on whatever is current.
    await tester.tap(find.byType(IdMiniPlayer));
    await wait(tester, 3);
    await binding.takeScreenshot('06-player');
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
    final offline = scope.offline;
    expect(offline, isNotNull);
    // Synthetic WAV data only: exercising the local file store and real decoder
    // must not depend on an account or on the remote catalogue.
    final ByteData wav = ByteData(44 + 8000 * 8 * 2);
    final Uint8List bytes = wav.buffer.asUint8List();
    void text(int offset, String value) =>
        bytes.setRange(offset, offset + value.length, value.codeUnits);
    text(0, 'RIFF');
    wav.setUint32(4, bytes.length - 8, Endian.little);
    text(8, 'WAVEfmt ');
    wav.setUint32(16, 16, Endian.little);
    wav.setUint16(20, 1, Endian.little);
    wav.setUint16(22, 1, Endian.little);
    wav.setUint32(24, 8000, Endian.little);
    wav.setUint32(28, 16000, Endian.little);
    wav.setUint16(32, 2, Endian.little);
    wav.setUint16(34, 16, Endian.little);
    text(36, 'data');
    wav.setUint32(40, bytes.length - 44, Endian.little);
    await offline!
        .importAudio('تجربة محلية.wav', Stream<List<int>>.value(bytes));
    await tester.ensureVisible(find.text('مكتبتي المحلية'));
    await tester.tap(find.text('مكتبتي المحلية'));
    await wait(tester, 2);
    await tester.tap(find.text('تجربة محلية'));
    await wait(tester, 3);
    expect(scope.player.current?.id, isNegative);
    expect(
        scope.player.position, greaterThan(const Duration(milliseconds: 500)));
    await binding.takeScreenshot('11-local-audio');
  });
}
