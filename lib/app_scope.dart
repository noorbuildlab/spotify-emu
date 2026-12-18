import 'package:flutter/widgets.dart';

import 'audio/player_controller.dart';
import 'data/library_store.dart';
import 'data/soundcloud_api.dart';

/// Holds the three long-lived services for the whole app.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.api,
    required this.library,
    required this.player,
    required super.child,
  });

  final SoundCloudApi api;
  final LibraryStore library;
  final PlayerController player;

  static AppScope of(BuildContext context) {
    final AppScope? scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      api != oldWidget.api || library != oldWidget.library || player != oldWidget.player;
}
