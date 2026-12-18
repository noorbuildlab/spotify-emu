import 'package:flutter/material.dart';

import '../audio/player_controller.dart';
import '../models.dart';
import '../theme.dart';
import 'common.dart';

/// The bar that sits above the bottom navigation while something is playing.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.player, required this.onTap});

  final PlayerController player;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: player,
      builder: (BuildContext context, Widget? child) {
        final Track? track = player.current;
        if (track == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
          child: Material(
            color: const Color(0xFF1F1F1F),
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                height: 56,
                child: Stack(
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Artwork(url: track.artworkSmall(), size: 40),
                        ),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                track.artistName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: player.toggle,
                          icon: Icon(
                            player.isPlaying ? Icons.pause : Icons.play_arrow,
                            color: AppColors.text,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _ProgressLine(player: player),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.player});

  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      initialData: player.position,
      builder: (BuildContext context, AsyncSnapshot<Duration> snapshot) {
        final Duration total = player.duration;
        final double value = total.inMilliseconds <= 0
            ? 0
            : (snapshot.data ?? Duration.zero).inMilliseconds / total.inMilliseconds;
        return LinearProgressIndicator(
          value: value.clamp(0.0, 1.0),
          minHeight: 2,
          backgroundColor: const Color(0xFF3A3A3A),
          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.text),
        );
      },
    );
  }
}
