import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../app_scope.dart';
import '../models.dart';
import '../theme.dart';
import 'common.dart';

void showSnack(BuildContext context, String message) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    content: Text(message),
    duration: const Duration(seconds: 2),
    margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
  ));
}

/// The three-dot menu for a track.
Future<void> showTrackSheet(
  BuildContext context,
  Track track, {
  String? removeFromPlaylistId,
}) async {
  final AppScope scope = AppScope.of(context);
  final bool liked = scope.library.isLiked(track.id);
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surfaceHigh,
    builder: (BuildContext sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: <Widget>[
                  Artwork(url: track.artworkSmall(), size: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 3),
                        Text(track.artistName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: AppColors.divider, height: 1),
            _SheetAction(
              icon: liked ? Icons.favorite : Icons.favorite_border,
              label: liked ? 'Remove from Liked Songs' : 'Add to Liked Songs',
              onTap: () async {
                Navigator.of(sheetContext).pop();
                final bool now = await scope.library.toggleLike(track);
                if (context.mounted) {
                  showSnack(context, now ? 'Added to Liked Songs' : 'Removed from Liked Songs');
                }
              },
            ),
            _SheetAction(
              icon: Icons.playlist_add,
              label: 'Add to playlist',
              onTap: () {
                Navigator.of(sheetContext).pop();
                showAddToPlaylistSheet(context, track);
              },
            ),
            _SheetAction(
              icon: Icons.queue_music,
              label: 'Add to queue',
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await scope.player.addToQueue(track);
                if (context.mounted) showSnack(context, 'Added to queue');
              },
            ),
            if (removeFromPlaylistId != null)
              _SheetAction(
                icon: Icons.remove_circle_outline,
                label: 'Remove from this playlist',
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  await scope.library.removeTrackFromPlaylist(removeFromPlaylistId, track.id);
                  if (context.mounted) showSnack(context, 'Removed from playlist');
                },
              ),
            _SheetAction(
              icon: Icons.share_outlined,
              label: 'Share',
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await _shareTrack(track);
              },
            ),
            _SheetAction(
              icon: Icons.link,
              label: 'Copy link',
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await Clipboard.setData(ClipboardData(text: _trackLink(track)));
                if (context.mounted) showSnack(context, 'Link copied');
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

String _trackLink(Track track) =>
    track.permalinkUrl ?? 'https://soundcloud.com/tracks/${track.id}';

Future<void> _shareTrack(Track track) async {
  final String text = '${track.title} — ${track.artistName}\n${_trackLink(track)}';
  try {
    await Share.share(text, subject: track.title);
  } catch (_) {
    // Sharing is best effort; the copy action still works.
  }
}

Future<void> showAddToPlaylistSheet(BuildContext context, Track track) async {
  final AppScope scope = AppScope.of(context);
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surfaceHigh,
    builder: (BuildContext sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 18, 16, 6),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Add to playlist',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add, color: AppColors.text),
              title: const Text('New playlist', style: TextStyle(fontWeight: FontWeight.w600)),
              onTap: () async {
                final String? name = await promptForName(
                  context,
                  title: 'New playlist',
                  hint: 'Playlist name',
                );
                if (name == null) return;
                final playlist = await scope.library.createPlaylist(name);
                final bool added = await scope.library.addTrackToPlaylist(playlist.id, track);
                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                if (context.mounted) {
                  showSnack(context, added ? 'Added to ${playlist.name}' : 'Playlist created');
                }
              },
            ),
            if (scope.library.playlists.isEmpty)
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('No playlists yet. Make one above.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13)),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: scope.library.playlists.length,
                  itemBuilder: (BuildContext context, int i) {
                    final playlist = scope.library.playlists[i];
                    final bool already =
                        playlist.tracks.any((Track t) => t.id == track.id);
                    return ListTile(
                      leading: Artwork(url: playlist.artworkSmall(), size: 40),
                      title: Text(playlist.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(pluralSongs(playlist.tracks.length),
                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      trailing: already
                          ? const Icon(Icons.check, color: AppColors.accent, size: 20)
                          : null,
                      onTap: () async {
                        final bool added =
                            await scope.library.addTrackToPlaylist(playlist.id, track);
                        if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                        if (context.mounted) {
                          showSnack(
                            context,
                            added ? 'Added to ${playlist.name}' : 'Already in ${playlist.name}',
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            const SizedBox(height: 12),
          ],
        ),
      );
    },
  );
}

Future<String?> promptForName(
  BuildContext context, {
  required String title,
  String hint = 'Name',
  String? initial,
  String confirmLabel = 'Create',
}) {
  final TextEditingController controller = TextEditingController(text: initial ?? '');
  return showDialog<String>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.faint),
            filled: true,
            fillColor: const Color(0xFF2F2F2F),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(6),
              borderSide: BorderSide.none,
            ),
          ),
          style: const TextStyle(color: AppColors.text),
          onSubmitted: (String value) => Navigator.of(dialogContext).pop(value.trim()),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(confirmLabel, style: const TextStyle(color: AppColors.accent)),
          ),
        ],
      );
    },
  );
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.text, size: 22),
      title: Text(label, style: const TextStyle(fontSize: 15)),
      dense: true,
      onTap: onTap,
    );
  }
}
