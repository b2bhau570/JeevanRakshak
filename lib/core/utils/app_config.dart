class AppConfig {
  const AppConfig._();

  static const String aiChatEndpoint = String.fromEnvironment(
    'AI_CHAT_ENDPOINT',
    defaultValue: 'https://your-render-service.onrender.com/chat',
  );

  static bool get hasAiEndpoint =>
      aiChatEndpoint.isNotEmpty &&
      !aiChatEndpoint.contains('your-render-service.onrender.com');
}

