import 'dart:convert';

import 'package:http/http.dart' as http;

import '../utils/app_config.dart';
import 'app_repositories.dart';

class AiChatService {
  const AiChatService();

  Future<String> sendMessage(String message) async {
    if (!AppConfig.hasAiEndpoint) {
      throw const AppException(
        'AI chat endpoint is not configured. Pass --dart-define=AI_CHAT_ENDPOINT=https://your-render-service.onrender.com/chat',
      );
    }

    final uri = Uri.parse(AppConfig.aiChatEndpoint);
    final response = await http.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
      },
      body: jsonEncode(<String, dynamic>{
        'message': message,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AppException(
        'AI backend failed with status ${response.statusCode}: ${response.body}',
      );
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const AppException('AI backend returned an invalid response shape.');
    }

    final reply = decoded['reply']?.toString().trim();
    if (reply == null || reply.isEmpty) {
      throw const AppException('AI backend did not return a reply field.');
    }

    return reply;
  }
}
