import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../text_dir.dart';
import '../theme.dart';

/// Square (or round) cover art with a quiet placeholder while it loads.
class Artwork extends StatelessWidget {
  const Artwork({
    super.key,
    required this.url,
    this.size = 48,
    this.radius = 4,
    this.icon = Icons.music_note,
  });

  final String? url;
  final double size;
  final double radius;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final Widget placeholder = Container(
      width: size,
      height: size,
      color: AppColors.surfaceHigh,
      alignment: Alignment.center,
      child: Icon(icon, size: size * 0.38, color: AppColors.faint),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: (url == null || url!.isEmpty)
            ? placeholder
            : CachedNetworkImage(
                imageUrl: url!,
                width: size,
                height: size,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 180),
                placeholder: (BuildContext context, String url) => placeholder,
                errorWidget: (BuildContext context, String url, Object error) => placeholder,
              ),
      ),
    );
  }
}

/// A pulsing grey block. Skeletons, not spinners.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, required this.height, this.radius = 4});

  final double? width;
  final double height;
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final Color color =
            Color.lerp(AppColors.surface, AppColors.surfaceHigh, _controller.value)!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

class TrackListSkeleton extends StatelessWidget {
  const TrackListSkeleton({super.key, this.rows = 7, this.padding = const EdgeInsets.symmetric(horizontal: 16)});

  final int rows;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List<Widget>.generate(rows, (int i) {
        return Padding(
          padding: padding.add(const EdgeInsets.symmetric(vertical: 7)),
          child: Row(
            children: <Widget>[
              const Skeleton(width: 48, height: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Skeleton(width: 120 + (i % 3) * 40, height: 13),
                    const SizedBox(height: 8),
                    Skeleton(width: 70 + (i % 2) * 30, height: 11),
                  ],
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}

class CardRowSkeleton extends StatelessWidget {
  const CardRowSkeleton({super.key, this.height = 196, this.count = 3});

  final double height;
  final int count;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (BuildContext context, int i) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const <Widget>[
            Skeleton(width: 150, height: 150, radius: 8),
            SizedBox(height: 10),
            Skeleton(width: 110, height: 12),
            SizedBox(height: 6),
            Skeleton(width: 70, height: 10),
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry, this.compact = false});

  final String message;
  final VoidCallback? onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: compact ? 24 : 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.cloud_off, size: compact ? 32 : 44, color: AppColors.muted),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.muted, fontSize: 14, height: 1.4),
          ),
          if (onRetry != null) ...<Widget>[
            const SizedBox(height: 12),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.text,
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
              child: const Text('Try again'),
            ),
          ],
        ],
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 44, color: AppColors.faint),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
            ),
          ],
          if (action != null) ...<Widget>[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title, this.onSeeAll, this.padding});

  final String title;
  final VoidCallback? onSeeAll;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(16, 20, 8, 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.3),
            ),
          ),
          if (onSeeAll != null)
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.muted,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.4),
              ),
              child: const Text('SEE ALL'),
            ),
        ],
      ),
    );
  }
}

class MediaCard extends StatelessWidget {
  const MediaCard({
    super.key,
    required this.title,
    required this.artworkUrl,
    this.subtitle,
    this.onTap,
    this.width = 150,
    this.circle = false,
    this.icon = Icons.music_note,
    this.badge,
    this.onLongPress,
  });

  final String title;
  final String? artworkUrl;
  final String? subtitle;
  final VoidCallback? onTap;
  final double width;
  final bool circle;
  final IconData icon;
  final String? badge;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Stack(
              children: <Widget>[
                Artwork(
                  url: artworkUrl,
                  size: width,
                  radius: circle ? width / 2 : 6,
                  icon: icon,
                ),
                if (badge != null)
                  Positioned(
                    left: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.6),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: dirOf(title),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: dirOf(subtitle!),
                style: const TextStyle(fontSize: 12, color: AppColors.muted, height: 1.3),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
