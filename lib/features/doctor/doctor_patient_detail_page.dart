import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/models/app_models.dart';
import '../../core/services/app_repositories.dart';
import '../../core/services/report_service.dart';
import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../chat/chat_thread_page.dart';

class DoctorPatientDetailPage extends StatefulWidget {
  const DoctorPatientDetailPage({
    super.key,
    required this.doctor,
    required this.patient,
  });

  final AppUser doctor;
  final AppUser patient;

  @override
  State<DoctorPatientDetailPage> createState() => _DoctorPatientDetailPageState();
}

class _DoctorPatientDetailPageState extends State<DoctorPatientDetailPage> {
  Future<void> _openChat() async {
    final chatRepository = context.read<ChatRepository>();
    final String roomId = await chatRepository.ensureDirectRoom(
      me: widget.doctor,
      peer: widget.patient,
    );
    if (!mounted) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatThreadPage(
          currentUser: widget.doctor,
          roomId: roomId,
          roomTitle: widget.patient.fullName,
          isBotRoom: false,
        ),
      ),
    );
  }

  Future<void> _downloadReport(List<HealthReading> readings, HealthReading? latest) async {
    final reportService = context.read<ReportService>();
    final bytes = await reportService.buildPatientReport(
      patient: widget.patient,
      readings: readings,
      latestReading: latest,
      generatedBy: widget.doctor.fullName,
    );
    await reportService.printOrShareReport(
      bytes,
      'doctor_report_${widget.patient.deviceId ?? widget.patient.id}.pdf',
    );
    if (!mounted) {
      return;
    }
    showAppSnackBar(context, 'Patient report generated');
  }

  @override
  Widget build(BuildContext context) {
    final deviceId = widget.patient.deviceId;
    final healthRepository = context.read<HealthRepository>();

    if (deviceId == null || deviceId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.patient.fullName)),
        body: const Padding(
          padding: EdgeInsets.all(20),
          child: EmptyStateCard(
            title: 'Patient device not linked',
            message: 'This patient does not have an assigned device yet.',
            icon: Icons.portable_wifi_off_rounded,
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.patient.fullName)),
      body: StreamBuilder<HealthReading?>(
        stream: healthRepository.watchLatestReading(deviceId),
        builder: (BuildContext context, AsyncSnapshot<HealthReading?> latestSnapshot) {
          return StreamBuilder<List<HealthReading>>(
            stream: healthRepository.watchHistoricalReadings(deviceId),
            builder: (BuildContext context, AsyncSnapshot<List<HealthReading>> historySnapshot) {
              final latest = latestSnapshot.data;
              final readings = historySnapshot.data ?? const <HealthReading>[];

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppSectionCard(
                      title: widget.patient.fullName,
                      subtitle: 'Patient detail, live telemetry, historical context, and clinical handoff tools.',
                      action: Wrap(
                        spacing: 12,
                        children: <Widget>[
                          OutlinedButton.icon(
                            onPressed: _openChat,
                            icon: const Icon(Icons.chat_rounded),
                            label: const Text('Chat'),
                          ),
                          FilledButton.icon(
                            onPressed: () => _downloadReport(readings, latest),
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: const Text('Download PDF'),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('Email: ${widget.patient.email}'),
                          Text('Device ID: ${widget.patient.deviceId ?? 'Not linked'}'),
                          Text('Emergency contact: ${widget.patient.emergencyContact ?? 'Not added'}'),
                          const SizedBox(height: 12),
                          StatusPill(
                            label: latest?.isOnline == true ? 'Live monitoring active' : 'Device offline',
                            color: latest?.isOnline == true
                                ? const Color(0xFF16A34A)
                                : const Color(0xFF64748B),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    ResponsiveWrap(
                      children: <Widget>[
                        MetricCard(
                          title: 'Heart Rate',
                          value: latest == null ? '-- BPM' : '${latest.heartRate.toStringAsFixed(0)} BPM',
                          icon: Icons.favorite_rounded,
                          color: const Color(0xFFDC2626),
                          status: AppFormatters.statusForHeartRate(latest?.heartRate ?? 0),
                        ),
                        MetricCard(
                          title: 'SpO2',
                          value: latest == null ? '-- %' : '${latest.spo2.toStringAsFixed(0)} %',
                          icon: Icons.bubble_chart_outlined,
                          color: const Color(0xFF0284C7),
                          status: AppFormatters.statusForSpo2(latest?.spo2 ?? 0),
                        ),
                        MetricCard(
                          title: 'Temperature',
                          value: latest == null ? '-- °C' : '${AppFormatters.doubleFixed(latest.temperature)} °C',
                          icon: Icons.thermostat_rounded,
                          color: const Color(0xFFEA580C),
                          status: AppFormatters.statusForTemperature(latest?.temperature ?? 0),
                        ),
                        MetricCard(
                          title: 'Last Update',
                          value: latest == null ? '--' : AppFormatters.time.format(latest.timestamp),
                          icon: Icons.schedule_rounded,
                          color: const Color(0xFF16A34A),
                          status: latest?.isOnline == true ? 'Live' : 'Delayed',
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    AppSectionCard(
                      title: 'Trend Graph',
                      subtitle: 'Recent vitals trend for clinical review.',
                      child: SizedBox(
                        height: 300,
                        child: readings.isEmpty
                            ? const EmptyStateCard(
                                title: 'No records available',
                                message: 'Historical records synced to Firestore will appear here.',
                                icon: Icons.show_chart_rounded,
                              )
                            : _DoctorTrendChart(readings: readings.take(60).toList()),
                      ),
                    ),
                    const SizedBox(height: 20),
                    AppSectionCard(
                      title: 'History Table',
                      subtitle: 'Recent reading history for chartless review.',
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const <DataColumn>[
                            DataColumn(label: Text('Time')),
                            DataColumn(label: Text('Heart Rate')),
                            DataColumn(label: Text('SpO2')),
                            DataColumn(label: Text('Temperature')),
                            DataColumn(label: Text('Status')),
                          ],
                          rows: readings
                              .reversed
                              .take(20)
                              .map(
                                (HealthReading reading) => DataRow(
                                  cells: <DataCell>[
                                    DataCell(Text(AppFormatters.dateTime.format(reading.timestamp))),
                                    DataCell(Text(reading.heartRate.toStringAsFixed(0))),
                                    DataCell(Text(reading.spo2.toStringAsFixed(0))),
                                    DataCell(Text(AppFormatters.doubleFixed(reading.temperature))),
                                    DataCell(Text(reading.deviceStatus)),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DoctorTrendChart extends StatelessWidget {
  const _DoctorTrendChart({
    required this.readings,
  });

  final List<HealthReading> readings;

  @override
  Widget build(BuildContext context) {
    final List<FlSpot> heartRate = <FlSpot>[];
    final List<FlSpot> spo2 = <FlSpot>[];
    final List<FlSpot> temp = <FlSpot>[];

    for (int index = 0; index < readings.length; index++) {
      final item = readings[index];
      heartRate.add(FlSpot(index.toDouble(), item.heartRate));
      spo2.add(FlSpot(index.toDouble(), item.spo2));
      temp.add(FlSpot(index.toDouble(), item.temperature * 2));
    }

    return LineChart(
      LineChartData(
        borderData: FlBorderData(show: false),
        gridData: FlGridData(show: true, drawVerticalLine: false),
        titlesData: const FlTitlesData(
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        lineBarsData: <LineChartBarData>[
          LineChartBarData(spots: heartRate, color: const Color(0xFFDC2626), barWidth: 3, isCurved: true),
          LineChartBarData(spots: spo2, color: const Color(0xFF0284C7), barWidth: 3, isCurved: true),
          LineChartBarData(spots: temp, color: const Color(0xFFEA580C), barWidth: 3, isCurved: true),
        ],
      ),
    );
  }
}
