import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/app_models.dart';
import '../../core/services/app_repositories.dart';
import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common_widgets.dart';
import 'doctor_patient_detail_page.dart';

class DoctorDashboardPage extends StatefulWidget {
  const DoctorDashboardPage({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<DoctorDashboardPage> createState() => _DoctorDashboardPageState();
}

class _DoctorDashboardPageState extends State<DoctorDashboardPage> {
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userRepository = context.read<UserRepository>();

    return StreamBuilder<List<AppUser>>(
      stream: userRepository.watchPatients(doctorId: widget.user.id),
      builder: (BuildContext context, AsyncSnapshot<List<AppUser>> snapshot) {
        final String query = _searchController.text.trim().toLowerCase();
        final patients = (snapshot.data ?? const <AppUser>[])
            .where((AppUser patient) {
              if (query.isEmpty) {
                return true;
              }
              return patient.fullName.toLowerCase().contains(query) ||
                  (patient.deviceId ?? '').toLowerCase().contains(query);
            })
            .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AppSectionCard(
              title: 'Patient Monitor',
              subtitle: 'Search, filter, and review every patient device from one clinical workspace.',
              child: Wrap(
                spacing: 16,
                runSpacing: 16,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  SizedBox(
                    width: 320,
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Search by patient name or device ID',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  SegmentedButton<String>(
                    segments: const <ButtonSegment<String>>[
                      ButtonSegment<String>(value: 'All', label: Text('All')),
                      ButtonSegment<String>(value: 'Online', label: Text('Online')),
                      ButtonSegment<String>(value: 'Offline', label: Text('Offline')),
                    ],
                    selected: <String>{_statusFilter},
                    onSelectionChanged: (Set<String> value) {
                      setState(() => _statusFilter = value.first);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: patients.isEmpty
                  ? const EmptyStateCard(
                      title: 'No patients found',
                      message: 'Patients assigned to this doctor will appear here for live monitoring and chat.',
                      icon: Icons.health_and_safety_outlined,
                    )
                  : SingleChildScrollView(
                      child: ResponsiveWrap(
                        minWidth: 290,
                        children: patients.map((AppUser patient) {
                          return _DoctorPatientCard(
                            patient: patient,
                            statusFilter: _statusFilter,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => DoctorPatientDetailPage(
                                    doctor: widget.user,
                                    patient: patient,
                                  ),
                                ),
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _DoctorPatientCard extends StatelessWidget {
  const _DoctorPatientCard({
    required this.patient,
    required this.statusFilter,
    required this.onTap,
  });

  final AppUser patient;
  final String statusFilter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final healthRepository = context.read<HealthRepository>();
    final deviceId = patient.deviceId;

    return StreamBuilder<HealthReading?>(
      stream: deviceId == null ? Stream<HealthReading?>.value(null) : healthRepository.watchLatestReading(deviceId),
      builder: (BuildContext context, AsyncSnapshot<HealthReading?> snapshot) {
        final HealthReading? latest = snapshot.data;
        final bool isOnline = latest?.isOnline == true;
        if (statusFilter == 'Online' && !isOnline) {
          return const SizedBox.shrink();
        }
        if (statusFilter == 'Offline' && isOnline) {
          return const SizedBox.shrink();
        }

        return InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: AppScaffoldCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    UserBadge(name: patient.fullName),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(patient.fullName, style: Theme.of(context).textTheme.titleMedium),
                          Text(
                            'Device: ${patient.deviceId ?? 'Not linked'}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    StatusPill(
                      label: isOnline ? 'Online' : 'Offline',
                      color: isOnline ? const Color(0xFF16A34A) : const Color(0xFF64748B),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Last update: ${latest == null ? 'No live data' : AppFormatters.dateTime.format(latest.timestamp)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[
                    _MiniVitalChip(
                      icon: Icons.favorite_rounded,
                      color: const Color(0xFFDC2626),
                      label: latest == null ? '-- BPM' : '${latest.heartRate.toStringAsFixed(0)} BPM',
                    ),
                    _MiniVitalChip(
                      icon: Icons.bubble_chart_outlined,
                      color: const Color(0xFF0284C7),
                      label: latest == null ? '-- %' : '${latest.spo2.toStringAsFixed(0)} %',
                    ),
                    _MiniVitalChip(
                      icon: Icons.thermostat_rounded,
                      color: const Color(0xFFEA580C),
                      label: latest == null
                          ? '-- °C'
                          : '${AppFormatters.doubleFixed(latest.temperature)} °C',
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniVitalChip extends StatelessWidget {
  const _MiniVitalChip({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}
