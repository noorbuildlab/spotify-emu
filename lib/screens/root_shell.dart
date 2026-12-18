import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../audio/player_controller.dart';
import '../data/library_store.dart';
import '../theme.dart';
import '../widgets/mini_player.dart';
import '../widgets/sheets.dart';
import 'home_screen.dart';
import 'library_screen.dart';
import 'now_playing_screen.dart';
import 'search_screen.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<RootShell> createState() => _RootShellState();
}

class _RootShellState extends State<RootShell> with WidgetsBindingObserver {
  late int _index = widget.initialIndex;
  PlayerController? _player;
  LibraryStore? _library;
  String? _lastError;
  int? _lastTrackId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final AppScope scope = AppScope.of(context);
    _library = scope.library;
    if (_player != scope.player) {
      _player?.removeListener(_onPlayerChanged);
      _player = scope.player;
      _player!.addListener(_onPlayerChanged);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _player?.removeListener(_onPlayerChanged);
    super.dispose();
  }

  void _onPlayerChanged() {
    final PlayerController? player = _player;
    if (player == null) return;
    final track = player.current;
    if (track != null && track.id != _lastTrackId) {
      _lastTrackId = track.id;
      _library?.addRecent(track);
    }
    final String? error = player.error;
    if (error != null && error != _lastError) {
      _lastError = error;
      if (mounted) {
        showSnack(context, error);
        player.clearError();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      final LibraryStore? library = _library;
      if (library != null && !library.backgroundPlayback) {
        _player?.handler.pause();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppScope scope = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          children: <Widget>[
            Expanded(
              child: IndexedStack(
                index: _index,
                children: const <Widget>[
                  HomeScreen(),
                  SearchScreen(),
                  LibraryScreen(),
                ],
              ),
            ),
            MiniPlayer(player: scope.player, onTap: () => openNowPlaying(context)),
            _BottomNav(
              index: _index,
              onSelect: (int value) => setState(() => _index = value),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.nav,
      child: SizedBox(
        height: 58,
        child: Row(
          children: <Widget>[
            _NavItem(
              icon: Icons.home,
              outline: Icons.home_outlined,
              label: 'Home',
              selected: index == 0,
              onTap: () => onSelect(0),
            ),
            _NavItem(
              icon: Icons.search,
              outline: Icons.search,
              label: 'Search',
              selected: index == 1,
              onTap: () => onSelect(1),
            ),
            _NavItem(
              icon: Icons.library_music,
              outline: Icons.library_music_outlined,
              label: 'Your Library',
              selected: index == 2,
              onTap: () => onSelect(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.outline,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData outline;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color color = selected ? AppColors.text : AppColors.muted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(selected ? icon : outline, color: color, size: 25),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
