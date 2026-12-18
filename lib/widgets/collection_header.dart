import 'package:flutter/material.dart';

import '../theme.dart';
import 'common.dart';

/// The header a playlist, an artist or a liked-songs list shares.
class CollectionHeader extends StatelessWidget {
  const CollectionHeader({
    super.key,
    required this.title,
    required this.artworkUrl,
    this.kindLabel,
    this.meta,
    this.onPlay,
    this.onShuffle,
    this.circle = false,
    this.icon = Icons.queue_music,
    this.onMore,
  });

  final String title;
  final String? artworkUrl;
  final String? kindLabel;
  final String? meta;
  final VoidCallback? onPlay;
  final VoidCallback? onShuffle;
  final bool circle;
  final IconData icon;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Artwork(url: artworkUrl, size: 132, radius: circle ? 66 : 4, icon: icon),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (kindLabel != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          kindLabel!.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10.5,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        height: 1.15,
                      ),
                    ),
                    if (meta != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          meta!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.35),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              if (onPlay != null)
                _PlayButton(onPressed: onPlay!, size: 54)
              else
                const SizedBox(height: 54, width: 54),
              const SizedBox(width: 20),
              if (onShuffle != null)
                IconButton(
                  onPressed: onShuffle,
                  icon: const Icon(Icons.shuffle, color: AppColors.muted, size: 24),
                ),
              const Spacer(),
              if (onMore != null)
                IconButton(
                  onPressed: onMore,
                  icon: const Icon(Icons.more_vert, color: AppColors.muted, size: 22),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  const _PlayButton({required this.onPressed, this.size = 54});

  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accent,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: size,
          height: size,
          child: const Icon(Icons.play_arrow, color: Colors.black, size: 30),
        ),
      ),
    );
  }
}
