import 'package:flutter/material.dart';

import '../models.dart';
import '../text_dir.dart';
import '../theme.dart';
import 'common.dart';

/// One row in a track list: optional position number, art, title, artist.
class TrackTile extends StatelessWidget {
  const TrackTile({
    super.key,
    required this.track,
    this.index,
    this.onTap,
    this.onMore,
    this.showArtwork = true,
    this.isCurrent = false,
    this.trailingText,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
  });

  final Track track;
  final int? index;
  final VoidCallback? onTap;
  final VoidCallback? onMore;
  final bool showArtwork;
  final bool isCurrent;
  final String? trailingText;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: padding,
        child: Row(
          children: <Widget>[
            if (index != null)
              SizedBox(
                width: 26,
                child: Text(
                  '$index',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: isCurrent ? AppColors.accent : AppColors.muted,
                    fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            if (showArtwork) ...<Widget>[
              Artwork(url: track.artworkSmall(), size: 48),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: dirOf(track.title),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: isCurrent ? AppColors.accent : AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: <Widget>[
                      if (isCurrent) ...<Widget>[
                        const Icon(Icons.volume_up, size: 13, color: AppColors.accent),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          track.artistName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: dirOf(track.artistName),
                          style: const TextStyle(fontSize: 13, color: AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (trailingText != null) ...<Widget>[
              const SizedBox(width: 8),
              Text(trailingText!, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
            if (onMore != null)
              IconButton(
                onPressed: onMore,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.more_vert, size: 20, color: AppColors.muted),
              ),
          ],
        ),
      ),
    );
  }
}

/// A compact tile used inside the mini player and queue.
class TrackRowCompact extends StatelessWidget {
  const TrackRowCompact({
    super.key,
    required this.track,
    this.onTap,
    this.onMore,
    this.isCurrent = false,
    this.trailing,
  });

  final Track track;
  final VoidCallback? onTap;
  final VoidCallback? onMore;
  final bool isCurrent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: <Widget>[
            Artwork(url: track.artworkSmall(), size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: dirOf(track.title),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: isCurrent ? AppColors.accent : AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    track.artistName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textDirection: dirOf(track.artistName),
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing!,
            if (onMore != null)
              IconButton(
                onPressed: onMore,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.drag_handle, size: 20, color: AppColors.muted),
              ),
          ],
        ),
      ),
    );
  }
}
