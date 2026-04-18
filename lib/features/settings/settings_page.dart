import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../core/models/app_models.dart';
import '../../core/services/app_repositories.dart';
import '../../core/utils/app_constants.dart';
import '../../core/widgets/common_widgets.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.user,
  });

  final AppUser user;

  Future<void> _clearHistory(BuildContext context) async {
    final chatRepository = context.read<ChatRepository>();
    final messenger = ScaffoldMessenger.of(context);
    if (user.role != UserRole.patient) {
      showAppSnackBar(context, 'Clear history is available for the patient bot conversation only.');
      return;
    }
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Clear Bot History'),
        content: const Text('This will remove the Sanjeev Bot conversation for the current patient account.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    final roomId = await chatRepository.ensureBotRoom(user);
    await chatRepository.clearRoom(roomId);
    if (!context.mounted) {
      return;
    }
    messenger.showSnackBar(const SnackBar(content: Text('Bot history cleared')));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppSectionCard(
            title: 'Preferences',
            subtitle: 'Personalize visual theme, notifications, refresh behavior, and privacy defaults.',
            child: Column(
              children: <Widget>[
                SwitchListTile(
                  value: app.themeMode == ThemeMode.dark,
                  onChanged: (_) => app.toggleTheme(),
                  title: const Text('Theme Toggle'),
                  subtitle: const Text('Switch between light and dark mode.'),
                ),
                SwitchListTile(
                  value: app.notificationsEnabled,
                  onChanged: app.setNotifications,
                  title: const Text('Notifications'),
                  subtitle: const Text('Enable or disable in-app alert notifications.'),
                ),
                SwitchListTile(
                  value: app.autoRefresh,
                  onChanged: app.setAutoRefresh,
                  title: const Text('Auto Refresh'),
                  subtitle: const Text('Refresh health cards and dashboard sections automatically.'),
                ),
                SwitchListTile(
                  value: app.privacyMode,
                  onChanged: app.setPrivacyMode,
                  title: const Text('Privacy Settings'),
                  subtitle: const Text('Hide sensitive information more aggressively in shared spaces.'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: app.languageCode,
                  decoration: const InputDecoration(
                    labelText: 'Language Selection',
                    prefixIcon: Icon(Icons.language_rounded),
                  ),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem<String>(value: 'en', child: Text('English')),
                    DropdownMenuItem<String>(value: 'hi', child: Text('Hindi')),
                    DropdownMenuItem<String>(value: 'bn', child: Text('Bengali')),
                    DropdownMenuItem<String>(value: 'or', child: Text('Odia')),
                    DropdownMenuItem<String>(value: 'ta', child: Text('Tamil')),
                  ],
                  onChanged: (String? value) {
                    if (value != null) {
                      app.setLanguageCode(value);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppSectionCard(
            title: 'Data & History',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Data interval: every ${AppConstants.refreshInterval.inSeconds} seconds'),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () => _clearHistory(context),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Clear History'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const AppSectionCard(
            title: 'App Info',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('App: JeevanRakshak'),
                Text('Purpose: IoT-based patient monitoring with Firebase-backed dashboards.'),
                Text('Stack: Flutter, Firebase Auth, Firestore, Realtime DB, Storage, Maps, Charts, PDF.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
