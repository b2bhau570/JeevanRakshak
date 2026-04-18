import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/app_models.dart';
import '../../core/services/app_repositories.dart';
import '../../core/widgets/common_widgets.dart';
import 'chat_thread_page.dart';

class ChatHomePage extends StatelessWidget {
  const ChatHomePage({
    super.key,
    required this.user,
  });

  final AppUser user;

  Future<void> _openBot(BuildContext context) async {
    final chatRepository = context.read<ChatRepository>();
    final roomId = await chatRepository.ensureBotRoom(user);
    if (!context.mounted) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadPage(
          currentUser: user,
          roomId: roomId,
          roomTitle: 'Sanjeev Bot',
          isBotRoom: true,
        ),
      ),
    );
  }

  Future<void> _openDoctorChat(BuildContext context, AppUser doctor) async {
    final chatRepository = context.read<ChatRepository>();
    final roomId = await chatRepository.ensureDirectRoom(me: user, peer: doctor);
    if (!context.mounted) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadPage(
          currentUser: user,
          roomId: roomId,
          roomTitle: doctor.fullName,
          isBotRoom: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chatRepository = context.read<ChatRepository>();
    final userRepository = context.read<UserRepository>();

    if (user.role == UserRole.admin) {
      return const EmptyStateCard(
        title: 'Admin chat oversight',
        message: 'Admin accounts do not participate directly in patient chats from this mobile app.',
        icon: Icons.admin_panel_settings_outlined,
      );
    }

    return StreamBuilder<List<ChatRoom>>(
      stream: chatRepository.watchRooms(user.id),
      builder: (BuildContext context, AsyncSnapshot<List<ChatRoom>> roomsSnapshot) {
        final rooms = roomsSnapshot.data ?? const <ChatRoom>[];

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (user.role == UserRole.patient) ...<Widget>[
                AppSectionCard(
                  title: 'Sanjeev Bot',
                  subtitle: 'Ask for a quick reading summary, device status explanation, or care guidance prompts.',
                  action: FilledButton.icon(
                    onPressed: () => _openBot(context),
                    icon: const Icon(Icons.smart_toy_outlined),
                    label: const Text('Open Bot'),
                  ),
                  child: const Text(
                    'Sanjeev Bot uses the latest Firebase health reading to help patients understand what to discuss with a doctor. It does not replace emergency care.',
                  ),
                ),
                const SizedBox(height: 20),
              ],
              AppSectionCard(
                title: user.role == UserRole.doctor ? 'Patient Chats' : 'Doctor Conversations',
                subtitle: 'Realtime Firestore messages ordered by the latest activity.',
                child: rooms.isEmpty
                    ? EmptyStateCard(
                        title: 'No chats yet',
                        message: user.role == UserRole.doctor
                            ? 'When patients start conversations, they will appear here.'
                            : 'Start a conversation with a doctor or Sanjeev Bot.',
                        icon: Icons.chat_bubble_outline_rounded,
                      )
                    : Column(
                        children: rooms.map((ChatRoom room) {
                          final MapEntry<String, String> peer = room.participantNames.entries.firstWhere(
                            (MapEntry<String, String> entry) => entry.key != user.id,
                            orElse: () => const MapEntry<String, String>('unknown', 'Conversation'),
                          );
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: UserBadge(name: peer.value),
                            title: Text(peer.value),
                            subtitle: Text(room.lastMessage ?? 'No messages yet'),
                            trailing: Text(
                              '${room.updatedAt.hour.toString().padLeft(2, '0')}:${room.updatedAt.minute.toString().padLeft(2, '0')}',
                            ),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ChatThreadPage(
                                    currentUser: user,
                                    roomId: room.id,
                                    roomTitle: peer.value,
                                    isBotRoom: room.isBotRoom,
                                  ),
                                ),
                              );
                            },
                          );
                        }).toList(),
                      ),
              ),
              if (user.role == UserRole.patient) ...<Widget>[
                const SizedBox(height: 20),
                StreamBuilder<List<AppUser>>(
                  stream: userRepository.watchDoctors(),
                  builder: (BuildContext context, AsyncSnapshot<List<AppUser>> doctorsSnapshot) {
                    final doctors = doctorsSnapshot.data ?? const <AppUser>[];
                    return AppSectionCard(
                      title: 'Available Doctors',
                      subtitle: 'Start a new conversation with your care team.',
                      child: doctors.isEmpty
                          ? const EmptyStateCard(
                              title: 'No doctors available',
                              message: 'Approved doctors will appear here after they complete onboarding.',
                              icon: Icons.local_hospital_outlined,
                            )
                          : Column(
                              children: doctors.map((AppUser doctor) {
                                return ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: UserBadge(name: doctor.fullName),
                                  title: Text(doctor.fullName),
                                  subtitle: Text('Doctor ID: ${doctor.doctorId ?? 'Not provided'}'),
                                  trailing: FilledButton.tonal(
                                    onPressed: () => _openDoctorChat(context, doctor),
                                    child: const Text('Chat'),
                                  ),
                                );
                              }).toList(),
                            ),
                    );
                  },
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
