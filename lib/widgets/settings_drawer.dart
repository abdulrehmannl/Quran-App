import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/audio_provider.dart';
import '../providers/quran_provider.dart';
import '../providers/settings_provider.dart';
import '../screens/about_screen.dart';

class SettingsDrawer extends StatefulWidget {
  const SettingsDrawer({super.key});

  @override
  State<SettingsDrawer> createState() => _SettingsDrawerState();
}

class _SettingsDrawerState extends State<SettingsDrawer> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AudioProvider>().refreshDownloadedSize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsProvider>();
    final audio = context.watch<AudioProvider>();

    return Drawer(
      backgroundColor: theme.colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.settings, size: 28, color: theme.colorScheme.primary),
                  const SizedBox(width: 16),
                  Text(
                    'Settings',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 8, bottom: 24),
                children: [
                  // Theme Toggle
                  ListTile(
                    leading: const Icon(Icons.brightness_6),
                    title: const Text('App Theme'),
                    trailing: DropdownButton<ThemeMode>(
                      value: settings.themeMode,
                      underline: const SizedBox(),
                      onChanged: (ThemeMode? mode) {
                        if (mode != null) settings.setThemeMode(mode);
                      },
                      items: const [
                        DropdownMenuItem(
                          value: ThemeMode.system,
                          child: Text('System'),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.light,
                          child: Text('Light'),
                        ),
                        DropdownMenuItem(
                          value: ThemeMode.dark,
                          child: Text('Dark'),
                        ),
                      ],
                    ),
                  ),
                  
                  // Bold Text Toggle
                  SwitchListTile(
                    secondary: const Icon(Icons.format_bold),
                    title: const Text('Bold Arabic Text'),
                    value: settings.isBoldText,
                    onChanged: (val) => settings.setBoldText(val),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Download Full Quran
                  ListTile(
                    leading: const Icon(Icons.cloud_download),
                    title: const Text('Download Full Quran Audio'),
                    subtitle: (audio.isDownloading || audio.isDownloadPaused)
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              LinearProgressIndicator(
                                value: audio.downloadProgress?.fraction ?? 0,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                audio.downloadProgress != null
                                    ? '${(audio.downloadProgress!.fraction * 100).toStringAsFixed(1)}% (${audio.downloadProgress!.completedFiles}/${audio.downloadProgress!.totalFiles} files) ${audio.isDownloadPaused ? "- Paused" : ""}'
                                    : 'Starting download...',
                              ),
                            ],
                          )
                        : null,
                    trailing: audio.isDownloading
                        ? IconButton(
                            icon: const Icon(Icons.pause_circle_filled, color: Colors.blue, size: 28),
                            onPressed: () {
                              context.read<AudioProvider>().cancelDownload(-1);
                            },
                          )
                        : audio.isDownloadPaused
                            ? IconButton(
                                icon: const Icon(Icons.play_circle_fill, color: Colors.green, size: 28),
                                onPressed: () async {
                                  final allAyahs = await context.read<QuranProvider>().getAllQuranAyahs();
                                  if (context.mounted) {
                                    context.read<AudioProvider>().downloadFullQuran(
                                      allAyahs: allAyahs,
                                      includeUrdu: true,
                                    );
                                  }
                                },
                              )
                            : null,
                    onTap: (audio.isDownloading || audio.isDownloadPaused)
                        ? null
                        : () async {
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (c) => const AlertDialog(
                                content: Row(
                                  children: [
                                    CircularProgressIndicator(),
                                    SizedBox(width: 16),
                                    Text('Preparing download...'),
                                  ],
                                ),
                              ),
                            );
                            
                            final allAyahs = await context.read<QuranProvider>().getAllQuranAyahs();
                            if (context.mounted) Navigator.pop(context); // Close dialog
                            
                            if (context.mounted) {
                              context.read<AudioProvider>().downloadFullQuran(
                                allAyahs: allAyahs,
                                includeUrdu: true,
                              );
                            }
                          },
                  ),

                  // Clear Data
                  ListTile(
                    leading: const Icon(Icons.delete_forever, color: Colors.red),
                    title: const Text(
                      'Clear Downloaded Audio',
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${audio.downloadedMb.toStringAsFixed(1)} MB used',
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Clear Audio Data?'),
                          content: const Text(
                            'This will delete all downloaded Arabic and Urdu audio files. You will need to download them again to listen offline.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cancel'),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(foregroundColor: Colors.red),
                              onPressed: () {
                                context.read<AudioProvider>().clearAllAudioData();
                                Navigator.pop(context);
                              },
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 8),

                  // About Section
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('About Quran App'),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const AboutScreen()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
