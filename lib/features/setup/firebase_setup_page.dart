import 'package:flutter/material.dart';

import '../../core/widgets/common_widgets.dart';

class FirebaseSetupPage extends StatelessWidget {
  const FirebaseSetupPage({
    super.key,
    this.errorMessage,
  });

  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: AppSectionCard(
                title: 'Firebase Setup Required',
                subtitle: 'The app is compiled, but Firebase still needs project-specific credentials.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    if (errorMessage != null) ...<Widget>[
                      Text(
                        errorMessage!,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.error,
                            ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    const Text('Complete these steps before using live data and authentication:'),
                    const SizedBox(height: 12),
                    const Text('1. Run flutterfire configure and replace lib/firebase_options.dart.'),
                    const Text('2. Add google-services.json to android/app/.'),
                    const Text('3. Add GoogleService-Info.plist to ios/Runner/.'),
                    const Text('4. Deploy firestore.rules, database.rules.json, and storage.rules.'),
                    const Text('5. OpenStreetMap is already keyless. No native map API key is required.'),
                    const Text('6. Pass --dart-define=AI_CHAT_ENDPOINT=https://your-render-service.onrender.com/chat.'),
                    const SizedBox(height: 18),
                    const EmptyStateCard(
                      title: 'Ready for Firebase wiring',
                      message:
                          'Once credentials are added, restart the app and the login flow, dashboards, chat, maps, and reports will become available.',
                      icon: Icons.cloud_done_outlined,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
