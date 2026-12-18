import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../data/library_store.dart';
import '../theme.dart';
import '../widgets/sheets.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
        title: const Text('Settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      ),
      body: ListenableBuilder(
        listenable: scope.library,
        builder: (BuildContext context, Widget? child) {
          final LibraryStore library = scope.library;
          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: <Widget>[
              const _SectionLabel('Profile'),
              ListTile(
                leading: const Icon(Icons.person_outline, color: AppColors.text),
                title: const Text('Display name'),
                subtitle: Text(
                  library.displayName.isEmpty ? 'Not set' : library.displayName,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                trailing: const Icon(Icons.edit_outlined, color: AppColors.muted, size: 20),
                onTap: () async {
                  final String? name = await promptForName(
                    context,
                    title: 'Display name',
                    initial: library.displayName,
                    confirmLabel: 'Save',
                  );
                  if (name != null && name.isNotEmpty) {
                    await library.setDisplayName(name);
                  }
                },
              ),
              const Divider(color: AppColors.divider, height: 24),
              const _SectionLabel('Playback'),
              SwitchListTile(
                value: library.backgroundPlayback,
                onChanged: library.setBackgroundPlayback,
                activeColor: Colors.black,
                activeTrackColor: AppColors.accent,
                title: const Text('Background playback'),
                subtitle: const Text(
                  'Keep playing when you leave the app',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
              ),
              SwitchListTile(
                value: library.autoplay,
                onChanged: library.setAutoplay,
                activeColor: Colors.black,
                activeTrackColor: AppColors.accent,
                title: const Text('Autoplay'),
                subtitle: const Text(
                  'Add similar tracks when the queue runs out',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
              ),
              SwitchListTile(
                value: library.dataSaver,
                onChanged: library.setDataSaver,
                activeColor: Colors.black,
                activeTrackColor: AppColors.accent,
                title: const Text('Data saver'),
                subtitle: const Text(
                  'Load smaller cover art',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
              ),
              const Divider(color: AppColors.divider, height: 24),
              const _SectionLabel('Storage'),
              ListTile(
                leading: const Icon(Icons.cleaning_services_outlined, color: AppColors.text),
                title: const Text('Clear cached catalogue'),
                subtitle: const Text(
                  'Frees the saved search and chart responses',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                onTap: () {
                  scope.api.clearCache();
                  showSnack(context, 'Catalogue cache cleared');
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.danger),
                title: const Text('Reset library', style: TextStyle(color: AppColors.danger)),
                subtitle: const Text(
                  'Removes liked songs, your playlists and your name from this phone',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                ),
                onTap: () async {
                  final bool? ok = await showDialog<bool>(
                    context: context,
                    builder: (BuildContext dialogContext) => AlertDialog(
                      title: const Text('Reset library?'),
                      content: const Text(
                          'Liked songs, your playlists and your display name are removed. This cannot be undone.'),
                      actions: <Widget>[
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(false),
                          child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(true),
                          child: const Text('Reset', style: TextStyle(color: AppColors.danger)),
                        ),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  await library.resetLibrary();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(builder: (_) => const OnboardingScreen()),
                    (Route<dynamic> route) => false,
                  );
                },
              ),
              const Divider(color: AppColors.divider, height: 24),
              const _SectionLabel('About'),
              const ListTile(
                leading: Icon(Icons.info_outline, color: AppColors.text),
                title: Text('Version'),
                trailing: Text('1.0.0', style: TextStyle(color: AppColors.muted)),
              ),
              const ListTile(
                leading: Icon(Icons.graphic_eq, color: AppColors.accent),
                title: Text('Music'),
                subtitle: Text(
                  'Catalogue and streams come from SoundCloud. Nothing is downloaded, everything is streamed.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 10.5,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w700,
          color: AppColors.faint,
        ),
      ),
    );
  }
}
