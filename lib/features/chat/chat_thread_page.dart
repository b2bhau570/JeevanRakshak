import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/app_models.dart';
import '../../core/services/ai_chat_service.dart';
import '../../core/services/app_repositories.dart';
import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common_widgets.dart';

class ChatThreadPage extends StatefulWidget {
  const ChatThreadPage({
    super.key,
    required this.currentUser,
    required this.roomId,
    required this.roomTitle,
    required this.isBotRoom,
  });

  final AppUser currentUser;
  final String roomId;
  final String roomTitle;
  final bool isBotRoom;

  @override
  State<ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<ChatThreadPage> {
  final TextEditingController _messageController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending) {
      return;
    }
    setState(() => _sending = true);

    final chatRepository = context.read<ChatRepository>();
    final healthRepository = context.read<HealthRepository>();
    final aiChatService = context.read<AiChatService>();

    try {
      await chatRepository.sendMessage(
        roomId: widget.roomId,
        sender: widget.currentUser,
        text: text,
        isBotRoom: widget.isBotRoom,
      );

      _messageController.clear();

      if (widget.isBotRoom) {
        final HealthReading? latest = widget.currentUser.deviceId == null
            ? null
            : await healthRepository.watchLatestReading(widget.currentUser.deviceId!).first;
        final reply = await aiChatService.sendMessage(
          _buildBotPrompt(
            userMessage: text,
            latestReading: latest,
          ),
        );
        await chatRepository.sendBotReply(
          roomId: widget.roomId,
          reply: reply,
        );
      }
    } on AppException catch (error) {
      if (mounted) {
        showAppSnackBar(context, error.message);
      }
    } catch (error) {
      if (mounted) {
        showAppSnackBar(context, error.toString());
      }
    }

    if (mounted) {
      setState(() => _sending = false);
    }
  }

  String _buildBotPrompt({
    required String userMessage,
    required HealthReading? latestReading,
  }) {
    final vitalsSummary = latestReading == null
        ? 'No live vitals are currently available from Firebase.'
        : 'Latest vitals from the ESP32 device: '
            'heartRate=${latestReading.heartRate.toStringAsFixed(0)} BPM, '
            'spo2=${latestReading.spo2.toStringAsFixed(0)}%, '
            'temperature=${AppFormatters.doubleFixed(latestReading.temperature)} deg C, '
            'deviceStatus=${latestReading.deviceStatus}, '
            'timestamp=${latestReading.timestamp.toIso8601String()}, '
            'latitude=${latestReading.latitude?.toStringAsFixed(6) ?? 'unavailable'}, '
            'longitude=${latestReading.longitude?.toStringAsFixed(6) ?? 'unavailable'}.';

    return 'You are Sanjeev Bot inside the JeevanRakshak healthcare app. '
        'Respond in a calm, concise, patient-friendly way. '
        'Do not claim to be a doctor. '
        'If readings look dangerous, clearly recommend immediate medical attention. '
        '$vitalsSummary '
        'User message: $userMessage';
  }

  Future<void> _clearHistory() async {
    await context.read<ChatRepository>().clearRoom(widget.roomId);
    if (!mounted) {
      return;
    }
    showAppSnackBar(context, 'Conversation cleared');
  }

  @override
  Widget build(BuildContext context) {
    final chatRepository = context.read<ChatRepository>();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.roomTitle),
        actions: <Widget>[
          if (widget.isBotRoom)
            IconButton(
              onPressed: _clearHistory,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: chatRepository.watchMessages(widget.roomId),
              builder: (BuildContext context, AsyncSnapshot<List<ChatMessage>> snapshot) {
                final messages = snapshot.data ?? const <ChatMessage>[];
                if (messages.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(20),
                    child: EmptyStateCard(
                      title: 'Start the conversation',
                      message: 'Your first message will appear here.',
                      icon: Icons.forum_outlined,
                    ),
                  );
                }
                return ListView.builder(
                  reverse: false,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length,
                  itemBuilder: (BuildContext context, int index) {
                    final message = messages[index];
                    final bool mine = message.senderId == widget.currentUser.id;
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        constraints: const BoxConstraints(maxWidth: 320),
                        decoration: BoxDecoration(
                          color: mine
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment:
                              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              message.senderName,
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(message.text),
                            const SizedBox(height: 6),
                            Text(
                              AppFormatters.time.format(message.createdAt),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Type a message',
                        prefixIcon: Icon(Icons.chat_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _sending ? null : _send,
                    child: _sending
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
