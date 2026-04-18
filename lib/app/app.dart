import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/models/app_models.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/common_widgets.dart';
import '../features/auth/auth_controller.dart';
import '../features/auth/login_page.dart';
import '../features/dashboard/dashboard_shell.dart';
import '../features/setup/firebase_setup_page.dart';
import 'app_controller.dart';

class JeevanRakshakApp extends StatelessWidget {
  const JeevanRakshakApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'JeevanRakshak',
      themeMode: app.themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const <Locale>[
        Locale('en'),
        Locale('hi'),
        Locale('bn'),
        Locale('or'),
        Locale('ta'),
      ],
      locale: app.locale,
      home: const AppBootstrapView(),
    );
  }
}

class AppBootstrapView extends StatelessWidget {
  const AppBootstrapView({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final auth = context.watch<AuthController>();

    if (app.isInitializing) {
      return const _LaunchScreen();
    }

    if (!app.firebaseReady) {
      return FirebaseSetupPage(errorMessage: app.firebaseError);
    }

    if (auth.firebaseUser != null && auth.profile == null) {
      return const _LaunchScreen(message: 'Syncing your healthcare profile...');
    }

    final AppUser? user = auth.profile;
    if (user == null) {
      return const LoginPage();
    }

    if (user.isArchived) {
      return Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: AppSectionCard(
                title: 'Account Disabled',
                subtitle: 'Please contact the admin team for access restoration.',
                child: FilledButton.icon(
                  onPressed: () => context.read<AuthController>().signOut(),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DashboardShell(user: user);
  }
}

class _LaunchScreen extends StatelessWidget {
  const _LaunchScreen({
    this.message = 'Preparing JeevanRakshak...',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text(
                  'JeevanRakshak',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
