import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../audio/player_controller.dart';
import '../audio/player_handler.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/sheets.dart';
import 'queue_screen.dart';

Future<void> openNowPlaying(BuildContext context) {
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => const NowPlayingScreen(),
      transitionsBuilder: (_, Animation<double> animation, __, Widget child) {
        return SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        );
      },
    ),
  );
}

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    final AppScope scope = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFF3A3A3A), Color(0xFF1A1A1A), AppColors.bg],
            stops: <double>[0, 0.45, 1],
          ),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[scope.player, scope.library]),
            builder: (BuildContext context, Widget? child) {
              final Track? track = scope.player.current;
              if (track == null) {
                return Column(
                  children: <Widget>[
                    _TopBar(contextLabel: '', onClose: () => Navigator.of(context).pop()),
                    const Expanded(
                      child: EmptyView(
                        icon: Icons.music_note,
                        title: 'Nothing is playing',
                        subtitle: 'Pick a track and it shows up here.',
                      ),
                    ),
                  ],
                );
              }
              return Column(
                children: <Widget>[
                  _TopBar(
                    contextLabel: scope.player.context,
                    onClose: () => Navigator.of(context).pop(),
                    onMore: () => showTrackSheet(context, track),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (BuildContext context, BoxConstraints constraints) {
                        final double art = (constraints.maxWidth - 56).clamp(120.0, 380.0);
                        return SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: constraints.maxHeight),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  const SizedBox(height: 12),
                                  _ArtworkBlock(url: track.artworkLarge(), size: art),
                                  const SizedBox(height: 28),
                                  _TitleRow(track: track, scope: scope),
                                  const SizedBox(height: 16),
                                  _Scrubber(
                                    player: scope.player,
                                    dragValue: _dragValue,
                                    onStart: (double v) => setState(() => _dragValue = v),
                                    onUpdate: (double v) => setState(() => _dragValue = v),
                                    onEnd: (double v) async {
                                      final Duration total = scope.player.duration;
                                      await scope.player.seek(Duration(
                                        milliseconds: (total.inMilliseconds * v).round(),
                                      ));
                                      if (mounted) setState(() => _dragValue = null);
                                    },
                                  ),
                                  const SizedBox(height: 4),
                                  _Transport(player: scope.player),
                                  const SizedBox(height: 8),
                                  _BottomBar(player: scope.player, track: track),
                                  const SizedBox(height: 12),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.contextLabel, required this.onClose, this.onMore});

  final String contextLabel;
  final VoidCallback onClose;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: <Widget>[
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down, size: 30, color: AppColors.text),
            onPressed: onClose,
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Text(
                  'PLAYING FROM',
                  style: TextStyle(
                    fontSize: 9.5,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w700,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  contextLabel.isEmpty ? 'Your queue' : contextLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (onMore != null)
            IconButton(
              icon: const Icon(Icons.more_vert, color: AppColors.text),
              onPressed: onMore,
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _ArtworkBlock extends StatelessWidget {
  const _ArtworkBlock({required this.url, required this.size});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withOpacity(0.45),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Artwork(url: url, size: size, radius: 8),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({required this.track, required this.scope});

  final Track track;
  final AppScope scope;

  @override
  Widget build(BuildContext context) {
    final bool liked = scope.library.isLiked(track.id);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                track.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                track.artistName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          onPressed: () async {
            final bool now = await scope.library.toggleLike(track);
            if (context.mounted) {
              showSnack(context, now ? 'Added to Liked Songs' : 'Removed from Liked Songs');
            }
          },
          icon: Icon(
            liked ? Icons.favorite : Icons.favorite_border,
            color: liked ? AppColors.accent : AppColors.muted,
            size: 26,
          ),
        ),
      ],
    );
  }
}

class _Scrubber extends StatelessWidget {
  const _Scrubber({
    required this.player,
    required this.dragValue,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
  });

  final PlayerController player;
  final double? dragValue;
  final ValueChanged<double> onStart;
  final ValueChanged<double> onUpdate;
  final ValueChanged<double> onEnd;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      initialData: player.position,
      builder: (BuildContext context, AsyncSnapshot<Duration> snapshot) {
        final Duration total = player.duration;
        final Duration position = snapshot.data ?? Duration.zero;
        final double max = total.inMilliseconds <= 0 ? 1 : total.inMilliseconds.toDouble();
        final double current = dragValue != null
            ? dragValue! * max
            : position.inMilliseconds.toDouble().clamp(0, max);
        final Duration shown = Duration(milliseconds: current.round());
        final int remaining =
            (total.inMilliseconds - shown.inMilliseconds).clamp(0, total.inMilliseconds);
        return Column(
          children: <Widget>[
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                thumbShape: RoundSliderThumbShape(
                  enabledThumbRadius: dragValue != null ? 8 : 5,
                ),
              ),
              child: Slider(
                min: 0,
                max: max,
                value: current.clamp(0, max),
                onChangeStart: onStart,
                onChanged: onUpdate,
                onChangeEnd: onEnd,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(formatDurationMs(shown.inMilliseconds),
                      style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                  Text('-${formatDurationMs(remaining)}',
                      style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Transport extends StatelessWidget {
  const _Transport({required this.player});

  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    final bool shuffle = player.shuffle;
    final RepeatMode repeat = player.repeat;
    final bool playing = player.isPlaying;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: <Widget>[
        IconButton(
          onPressed: player.toggleShuffle,
          icon: Icon(
            Icons.shuffle,
            color: shuffle ? AppColors.accent : AppColors.muted,
            size: 22,
          ),
        ),
        IconButton(
          onPressed: player.previous,
          icon: const Icon(Icons.skip_previous, color: AppColors.text, size: 36),
        ),
        Material(
          color: AppColors.text,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: player.toggle,
            child: SizedBox(
              width: 68,
              height: 68,
              child: Icon(
                playing ? Icons.pause : Icons.play_arrow,
                color: Colors.black,
                size: 38,
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: player.next,
          icon: const Icon(Icons.skip_next, color: AppColors.text, size: 36),
        ),
        IconButton(
          onPressed: player.cycleRepeat,
          icon: Icon(
            repeat == RepeatMode.one ? Icons.repeat_one : Icons.repeat,
            color: repeat == RepeatMode.off ? AppColors.muted : AppColors.accent,
            size: 22,
          ),
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.player, required this.track});

  final PlayerController player;
  final Track track;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        IconButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const QueueScreen()),
          ),
          icon: const Icon(Icons.queue_music, color: AppColors.muted, size: 24),
        ),
        IconButton(
          onPressed: () => showTrackSheet(context, track),
          icon: const Icon(Icons.share_outlined, color: AppColors.muted, size: 22),
        ),
      ],
    );
  }
}
