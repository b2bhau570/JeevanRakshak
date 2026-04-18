import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/app.dart';
import 'app/app_controller.dart';
import 'core/services/ai_chat_service.dart';
import 'core/services/app_repositories.dart';
import 'core/services/report_service.dart';
import 'features/auth/auth_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final appController = AppController();
  await appController.initialize();

  final authRepository = AuthRepository(appController);
  final userRepository = UserRepository(appController);
  final healthRepository = HealthRepository(appController);
  final chatRepository = ChatRepository(appController, healthRepository);
  final authController = AuthController(
    appController: appController,
    authRepository: authRepository,
    userRepository: userRepository,
    healthRepository: healthRepository,
  );
  await authController.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AppController>.value(value: appController),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<UserRepository>.value(value: userRepository),
        Provider<HealthRepository>.value(value: healthRepository),
        Provider<ChatRepository>.value(value: chatRepository),
        Provider<AiChatService>.value(value: const AiChatService()),
        Provider<ReportService>.value(value: const ReportService()),
        ChangeNotifierProvider<AuthController>.value(value: authController),
      ],
      child: const JeevanRakshakApp(),
    ),
  );
}
