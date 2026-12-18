import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  await integrationDriver(
    onScreenshot: (
      String name,
      List<int> bytes, [
      Map<String, Object?>? args,
    ]) async {
      final Directory dir = Directory('screenshots');
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      final File file = File('screenshots/$name.png');
      await file.writeAsBytes(bytes);
      stdout.writeln('screenshot saved: ${file.path} (${bytes.length} bytes)');
      return true;
    },
  );
}
