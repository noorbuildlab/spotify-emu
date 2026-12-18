import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../audio/player_controller.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/track_tile.dart';

class QueueScreen extends StatelessWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppScope scope = AppScope.of(context);
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Queue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      body: ListenableBuilder(
        listenable: scope.player,
        builder: (BuildContext context, Widget? child) {
          final PlayerController player = scope.player;
          final List<Track> queue = player.queue;
          final Track? current = player.current;
          final List<int> upcoming = <int>[
            for (int i = 0; i < queue.length; i++)
              if (i != player.currentIndex) i,
          ];
          if (queue.isEmpty) {
            return const EmptyView(
              icon: Icons.queue_music,
              title: 'The queue is empty',
              subtitle: 'Play something and the rest of the list shows up here.',
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: <Widget>[
              if (current != null) ...<Widget>[
                const SectionHeader(
                    title: 'Now playing', padding: EdgeInsets.fromLTRB(16, 12, 16, 4)),
                TrackRowCompact(track: current, isCurrent: true),
                const Divider(color: AppColors.divider, height: 24),
              ],
              if (upcoming.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text('Nothing queued after this track.',
                      style: TextStyle(color: AppColors.muted, fontSize: 13)),
                )
              else ...<Widget>[
                const SectionHeader(
                    title: 'Next up', padding: EdgeInsets.fromLTRB(16, 4, 16, 4)),
                ...upcoming.map((int i) => TrackRowCompact(
                      track: queue[i],
                      onTap: () => player.jumpTo(i),
                      onMore: () => _remove(context, player, i),
                    )),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _remove(BuildContext context, PlayerController player, int index) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await player.removeFromQueue(index);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(const SnackBar(
      content: Text('Removed from queue'),
      duration: Duration(seconds: 2),
      margin: EdgeInsets.fromLTRB(12, 0, 12, 12),
    ));
  }
}
