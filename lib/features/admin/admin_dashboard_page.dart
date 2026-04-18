import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/app_controller.dart';
import '../../core/models/app_models.dart';
import '../../core/services/app_repositories.dart';
import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../auth/auth_controller.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final TextEditingController _deviceIdController = TextEditingController();
  final TextEditingController _doctorIdController = TextEditingController();

  @override
  void dispose() {
    _deviceIdController.dispose();
    _doctorIdController.dispose();
    super.dispose();
  }

  Future<void> _addDevice() async {
    final id = _deviceIdController.text.trim();
    if (id.isEmpty) {
      showAppSnackBar(context, 'Enter a device ID first');
      return;
    }
    await context.read<HealthRepository>().addDevice(deviceId: id);
    _deviceIdController.clear();
    if (!mounted) {
      return;
    }
    showAppSnackBar(context, 'Device added to the registry');
  }

  Future<void> _addDoctorId() async {
    final id = _doctorIdController.text.trim();
    if (id.isEmpty) {
      showAppSnackBar(context, 'Enter a doctor ID first');
      return;
    }
    await context.read<HealthRepository>().addDoctorRegistry(
          doctorId: id,
          actorName: widget.user.fullName,
        );
    _doctorIdController.clear();
    if (!mounted) {
      return;
    }
    showAppSnackBar(context, 'Doctor ID approved for registration');
  }

  @override
  Widget build(BuildContext context) {
    final healthRepository = context.read<HealthRepository>();
    final userRepository = context.read<UserRepository>();
    final appController = context.watch<AppController>();

    return StreamBuilder<AdminStats>(
      stream: healthRepository.watchAdminStats(),
      builder: (BuildContext context, AsyncSnapshot<AdminStats> statsSnapshot) {
        final stats = statsSnapshot.data ?? AdminStats.empty;

        return StreamBuilder<List<AppUser>>(
          stream: userRepository.watchUsers(includeArchived: true),
          builder: (BuildContext context, AsyncSnapshot<List<AppUser>> usersSnapshot) {
            final users = usersSnapshot.data ?? const <AppUser>[];

            return StreamBuilder<List<DeviceModel>>(
              stream: healthRepository.watchDevices(),
              builder: (BuildContext context, AsyncSnapshot<List<DeviceModel>> devicesSnapshot) {
                final devices = devicesSnapshot.data ?? const <DeviceModel>[];

                return StreamBuilder<List<AppLog>>(
                  stream: healthRepository.watchLogs(),
                  builder: (BuildContext context, AsyncSnapshot<List<AppLog>> logsSnapshot) {
                    final logs = logsSnapshot.data ?? const <AppLog>[];

                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          ResponsiveWrap(
                            children: <Widget>[
                              MetricCard(
                                title: 'Total Users',
                                value: '${stats.totalUsers}',
                                icon: Icons.groups_rounded,
                                color: const Color(0xFF0284C7),
                              ),
                              MetricCard(
                                title: 'Total Devices',
                                value: '${stats.totalDevices}',
                                icon: Icons.developer_board_rounded,
                                color: const Color(0xFF7C3AED),
                              ),
                              MetricCard(
                                title: 'Online Devices',
                                value: '${stats.onlineDevices}',
                                icon: Icons.wifi_tethering_rounded,
                                color: const Color(0xFF16A34A),
                              ),
                              MetricCard(
                                title: 'Offline Devices',
                                value: '${stats.offlineDevices}',
                                icon: Icons.portable_wifi_off_rounded,
                                color: const Color(0xFF64748B),
                              ),
                              MetricCard(
                                title: 'Total Records',
                                value: '${stats.totalRecords}',
                                icon: Icons.storage_rounded,
                                color: const Color(0xFFEA580C),
                              ),
                              MetricCard(
                                title: 'Updates Today',
                                value: '${stats.updatesToday}',
                                icon: Icons.update_rounded,
                                color: const Color(0xFF0891B2),
                              ),
                              MetricCard(
                                title: 'Active Users',
                                value: '${stats.activeUsers}',
                                icon: Icons.monitor_heart_rounded,
                                color: const Color(0xFFBE123C),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          AppSectionCard(
                            title: 'Device Table',
                            subtitle: 'Monitor assigned devices, patient linkage, and last sync timestamps.',
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                columns: const <DataColumn>[
                                  DataColumn(label: Text('Device ID')),
                                  DataColumn(label: Text('User Name')),
                                  DataColumn(label: Text('Status')),
                                  DataColumn(label: Text('Last Updated')),
                                ],
                                rows: devices
                                    .map(
                                      (DeviceModel device) => DataRow(
                                        cells: <DataCell>[
                                          DataCell(Text(device.id)),
                                          DataCell(Text(
                                            users
                                                    .where((AppUser user) => user.id == device.userId)
                                                    .cast<AppUser?>()
                                                    .firstOrNull
                                                    ?.fullName ??
                                                'Unassigned',
                                          )),
                                          DataCell(
                                            StatusPill(
                                              label: device.isOnline ? 'Online' : device.status.label,
                                              color: device.isOnline
                                                  ? const Color(0xFF16A34A)
                                                  : const Color(0xFF64748B),
                                            ),
                                          ),
                                          DataCell(Text(AppFormatters.dateTime.format(device.lastUpdated))),
                                        ],
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          AppSectionCard(
                            title: 'User Management',
                            subtitle: 'Review users, change roles, or disable accounts.',
                            child: Column(
                              children: users.map((AppUser user) {
                                final bool protectedUser =
                                    user.email.toLowerCase() == 'pradhansatyabrata570@gmail.com';
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: AppScaffoldCard(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: <Widget>[
                                        UserBadge(name: user.fullName),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Text(user.fullName, style: Theme.of(context).textTheme.titleMedium),
                                              Text('${user.email} • ${user.role.label}'),
                                              if (user.deviceId != null && user.deviceId!.isNotEmpty)
                                                Text('Device ID: ${user.deviceId}'),
                                              if (user.doctorId != null && user.doctorId!.isNotEmpty)
                                                Text('Doctor ID: ${user.doctorId}'),
                                            ],
                                          ),
                                        ),
                                        if (user.isArchived)
                                          const StatusPill(
                                            label: 'Disabled',
                                            color: Color(0xFF64748B),
                                          ),
                                        const SizedBox(width: 12),
                                        PopupMenuButton<String>(
                                          enabled: !protectedUser,
                                          onSelected: (String value) async {
                                            final auth = context.read<AuthController>();
                                            final messenger = ScaffoldMessenger.of(context);
                                            if (value == 'disable') {
                                              await auth.softDeleteUser(user);
                                              if (!mounted) {
                                                return;
                                              }
                                              messenger.showSnackBar(
                                                const SnackBar(content: Text('User disabled')),
                                              );
                                              return;
                                            }
                                            await auth.assignRole(user, UserRole.fromValue(value));
                                            if (!mounted) {
                                              return;
                                            }
                                            messenger.showSnackBar(
                                              const SnackBar(content: Text('Role updated')),
                                            );
                                          },
                                          itemBuilder: (BuildContext context) => const <PopupMenuEntry<String>>[
                                            PopupMenuItem<String>(value: 'admin', child: Text('Assign Admin')),
                                            PopupMenuItem<String>(value: 'doctor', child: Text('Assign Doctor')),
                                            PopupMenuItem<String>(value: 'patient', child: Text('Assign Patient')),
                                            PopupMenuDivider(),
                                            PopupMenuItem<String>(value: 'disable', child: Text('Disable User')),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                          const SizedBox(height: 20),
                          AppSectionCard(
                            title: 'Access Control',
                            subtitle: 'Add device IDs and doctor IDs used during onboarding.',
                            child: Column(
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: TextField(
                                        controller: _deviceIdController,
                                        decoration: const InputDecoration(
                                          labelText: 'Add Device ID',
                                          prefixIcon: Icon(Icons.developer_board_outlined),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    FilledButton.icon(
                                      onPressed: _addDevice,
                                      icon: const Icon(Icons.add_circle_outline_rounded),
                                      label: const Text('Add Device'),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: TextField(
                                        controller: _doctorIdController,
                                        decoration: const InputDecoration(
                                          labelText: 'Add Doctor ID',
                                          prefixIcon: Icon(Icons.badge_outlined),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    FilledButton.tonalIcon(
                                      onPressed: _addDoctorId,
                                      icon: const Icon(Icons.verified_user_outlined),
                                      label: const Text('Approve Doctor ID'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          AppSectionCard(
                            title: 'System Logs',
                            subtitle: 'Recent admin and system actions from Firestore.',
                            child: logs.isEmpty
                                ? const EmptyStateCard(
                                    title: 'No system logs yet',
                                    message: 'Logs generated by onboarding, role assignment, and reports will appear here.',
                                    icon: Icons.receipt_long_outlined,
                                  )
                                : Column(
                                    children: logs.take(20).map((AppLog log) {
                                      return ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: CircleAvatar(
                                          backgroundColor:
                                              Theme.of(context).colorScheme.primaryContainer,
                                          child: const Icon(Icons.history_edu_outlined),
                                        ),
                                        title: Text(log.action),
                                        subtitle: Text(
                                          '${AppFormatters.dateTime.format(log.timestamp)}'
                                          '${log.entityId == null ? '' : ' • ${log.entityId}'}'
                                          '${log.details == null ? '' : ' • ${log.details}'}',
                                        ),
                                        trailing: Text(log.type),
                                      );
                                    }).toList(),
                                  ),
                          ),
                          const SizedBox(height: 20),
                          AppSectionCard(
                            title: 'Quick Settings',
                            subtitle: 'Admin-facing app preferences for the current device session.',
                            child: Column(
                              children: <Widget>[
                                SwitchListTile(
                                  value: appController.themeMode == ThemeMode.dark,
                                  onChanged: (_) => appController.toggleTheme(),
                                  title: const Text('Dark Theme'),
                                  subtitle: const Text('Switch between light and dark healthcare palettes.'),
                                ),
                                SwitchListTile(
                                  value: appController.notificationsEnabled,
                                  onChanged: appController.setNotifications,
                                  title: const Text('Notifications'),
                                  subtitle: const Text('Enable device and alert notifications.'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
