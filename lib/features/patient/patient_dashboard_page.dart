import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlng;
import 'package:provider/provider.dart';

import '../../core/models/app_models.dart';
import '../../core/services/app_repositories.dart';
import '../../core/services/report_service.dart';
import '../../core/utils/app_formatters.dart';
import '../../core/widgets/common_widgets.dart';

class PatientDashboardPage extends StatefulWidget {
  const PatientDashboardPage({
    super.key,
    required this.user,
  });

  final AppUser user;

  @override
  State<PatientDashboardPage> createState() => _PatientDashboardPageState();
}

class _PatientDashboardPageState extends State<PatientDashboardPage> {
  DateTime? _selectedDay;
  int _selectedWindowHours = 24;

  List<HealthReading> _filterReadings(List<HealthReading> readings) {
    if (_selectedDay != null) {
      return readings.where((HealthReading reading) {
        return reading.timestamp.year == _selectedDay!.year &&
            reading.timestamp.month == _selectedDay!.month &&
            reading.timestamp.day == _selectedDay!.day;
      }).toList();
    }

    final DateTime threshold = DateTime.now().subtract(Duration(hours: _selectedWindowHours));
    return readings.where((HealthReading reading) => reading.timestamp.isAfter(threshold)).toList();
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDay = picked);
    }
  }

  Future<void> _downloadReport({
    required List<HealthReading> readings,
    required HealthReading? latestReading,
  }) async {
    final reportService = context.read<ReportService>();
    final healthRepository = context.read<HealthRepository>();
    final bytes = await reportService.buildPatientReport(
      patient: widget.user,
      readings: readings,
      latestReading: latestReading,
      generatedBy: widget.user.fullName,
    );
    final fileName =
        'jeevanrakshak_${widget.user.deviceId ?? widget.user.id}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    await reportService.printOrShareReport(bytes, fileName);
    await healthRepository.uploadReport(
      userId: widget.user.id,
      fileName: fileName,
      bytes: bytes,
    );
    if (!mounted) {
      return;
    }
    showAppSnackBar(context, 'Report generated successfully');
  }

  @override
  Widget build(BuildContext context) {
    final deviceId = widget.user.deviceId;
    final healthRepository = context.read<HealthRepository>();

    if (deviceId == null || deviceId.isEmpty) {
      return const EmptyStateCard(
        title: 'No device linked',
        message: 'Your account does not have an ESP32 device assigned yet. Please contact admin support.',
        icon: Icons.developer_board_off_outlined,
      );
    }

    return StreamBuilder<HealthReading?>(
      stream: healthRepository.watchLatestReading(deviceId),
      builder: (BuildContext context, AsyncSnapshot<HealthReading?> latestSnapshot) {
        return StreamBuilder<List<HealthReading>>(
          stream: healthRepository.watchHistoricalReadings(deviceId),
          builder: (BuildContext context, AsyncSnapshot<List<HealthReading>> historySnapshot) {
            final latestReading = latestSnapshot.data;
            final readings = _filterReadings(historySnapshot.data ?? const <HealthReading>[]);

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ResponsiveWrap(
                    children: <Widget>[
                      MetricCard(
                        title: 'Heart Rate',
                        value: '${latestReading?.heartRate.toStringAsFixed(0) ?? '--'} BPM',
                        icon: Icons.favorite_rounded,
                        color: const Color(0xFFDC2626),
                        status: AppFormatters.statusForHeartRate(latestReading?.heartRate ?? 0),
                      ),
                      MetricCard(
                        title: 'SpO2',
                        value: '${latestReading?.spo2.toStringAsFixed(0) ?? '--'} %',
                        icon: Icons.bubble_chart_outlined,
                        color: const Color(0xFF0284C7),
                        status: AppFormatters.statusForSpo2(latestReading?.spo2 ?? 0),
                      ),
                      MetricCard(
                        title: 'Temperature',
                        value: latestReading == null
                            ? '--'
                            : '${AppFormatters.doubleFixed(latestReading.temperature)} °C',
                        icon: Icons.thermostat_rounded,
                        color: const Color(0xFFEA580C),
                        status: AppFormatters.statusForTemperature(latestReading?.temperature ?? 0),
                      ),
                      MetricCard(
                        title: 'Device Status',
                        value: latestReading?.isOnline == true ? 'Online' : 'Offline',
                        icon: Icons.sensors_rounded,
                        color: const Color(0xFF16A34A),
                        status: latestReading?.deviceStatus ?? 'offline',
                      ),
                      MetricCard(
                        title: 'Location',
                        value: latestReading?.hasLocation == true ? 'Available' : 'Unavailable',
                        icon: Icons.location_on_outlined,
                        color: const Color(0xFF7C3AED),
                        status: latestReading?.hasLocation == true ? 'Live marker ready' : 'Awaiting GPS',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppSectionCard(
                    title: 'Vitals Trend',
                    subtitle: 'Heart rate, SpO2, and temperature with quick time filters.',
                    action: Wrap(
                      spacing: 8,
                      children: <Widget>[
                        for (final hours in <int>[6, 24, 72])
                          ChoiceChip(
                            label: Text('${hours}H'),
                            selected: _selectedDay == null && _selectedWindowHours == hours,
                            onSelected: (_) {
                              setState(() {
                                _selectedDay = null;
                                _selectedWindowHours = hours;
                              });
                            },
                          ),
                        OutlinedButton.icon(
                          onPressed: _pickDay,
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(
                            _selectedDay == null
                                ? 'Pick date'
                                : AppFormatters.day.format(_selectedDay!),
                          ),
                        ),
                        if (_selectedDay != null)
                          IconButton(
                            onPressed: () => setState(() => _selectedDay = null),
                            icon: const Icon(Icons.clear_rounded),
                          ),
                      ],
                    ),
                    child: SizedBox(
                      height: 320,
                      child: readings.isEmpty
                          ? const EmptyStateCard(
                              title: 'No historical readings',
                              message: 'Once Firestore receives health records, the trend chart will appear here.',
                              icon: Icons.show_chart_rounded,
                            )
                          : _VitalsLineChart(readings: readings),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppSectionCard(
                    title: 'Calendar View',
                    subtitle: 'Daily reading table based on the selected date or active time window.',
                    child: _ReadingTable(readings: readings),
                  ),
                  const SizedBox(height: 20),
                  AppSectionCard(
                    title: 'Live Location',
                    subtitle: 'OpenStreetMap tiles update from the ESP32 GPS feed without any API key.',
                    child: SizedBox(
                      height: 280,
                      child: latestReading?.hasLocation == true
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: _LiveLocationMap(
                                latitude: latestReading!.latitude!,
                                longitude: latestReading.longitude!,
                              ),
                            )
                          : const EmptyStateCard(
                              title: 'Location unavailable',
                              message: 'No GPS coordinates have been synced from the ESP32 device yet.',
                              icon: Icons.location_disabled_outlined,
                            ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppSectionCard(
                    title: 'History Table',
                    subtitle: 'Latest healthcare telemetry rows from Firestore.',
                    action: FilledButton.icon(
                      onPressed: () => _downloadReport(
                        readings: readings,
                        latestReading: latestReading,
                      ),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('PDF Report'),
                    ),
                    child: _ReadingTable(
                      readings: readings.reversed.take(10).toList().reversed.toList(),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _VitalsLineChart extends StatelessWidget {
  const _VitalsLineChart({
    required this.readings,
  });

  final List<HealthReading> readings;

  @override
  Widget build(BuildContext context) {
    final List<FlSpot> heartRate = <FlSpot>[];
    final List<FlSpot> spo2 = <FlSpot>[];
    final List<FlSpot> temperature = <FlSpot>[];

    for (int index = 0; index < readings.length; index++) {
      final reading = readings[index];
      heartRate.add(FlSpot(index.toDouble(), reading.heartRate));
      spo2.add(FlSpot(index.toDouble(), reading.spo2));
      temperature.add(FlSpot(index.toDouble(), reading.temperature * 2));
    }

    return LineChart(
      LineChartData(
        minY: 0,
        gridData: FlGridData(show: true, drawVerticalLine: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              getTitlesWidget: (double value, TitleMeta meta) => Text(
                value.toStringAsFixed(0),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: readings.length < 6 ? 1 : (readings.length / 4).floorToDouble(),
              getTitlesWidget: (double value, TitleMeta meta) {
                final int index = value.round();
                if (index < 0 || index >= readings.length) {
                  return const SizedBox.shrink();
                }
                return Text(
                  AppFormatters.time.format(readings[index].timestamp),
                  style: Theme.of(context).textTheme.bodySmall,
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: <LineChartBarData>[
          _line(heartRate, const Color(0xFFDC2626)),
          _line(spo2, const Color(0xFF0284C7)),
          _line(temperature, const Color(0xFFEA580C)),
        ],
      ),
    );
  }

  LineChartBarData _line(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      isCurved: true,
      color: color,
      barWidth: 3,
      spots: spots,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(
        show: true,
        color: color.withValues(alpha: 0.08),
      ),
    );
  }
}

class _ReadingTable extends StatelessWidget {
  const _ReadingTable({
    required this.readings,
  });

  final List<HealthReading> readings;

  @override
  Widget build(BuildContext context) {
    if (readings.isEmpty) {
      return const EmptyStateCard(
        title: 'No readings available',
        message: 'Historical vitals will appear here after your device syncs data to Firestore.',
        icon: Icons.table_chart_outlined,
      );
    }

    return SingleChildScrollView(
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
            .map(
              (HealthReading reading) => DataRow(
                cells: <DataCell>[
                  DataCell(Text(AppFormatters.dateTime.format(reading.timestamp))),
                  DataCell(Text('${reading.heartRate.toStringAsFixed(0)} BPM')),
                  DataCell(Text('${reading.spo2.toStringAsFixed(0)} %')),
                  DataCell(Text('${AppFormatters.doubleFixed(reading.temperature)} °C')),
                  DataCell(Text(reading.deviceStatus)),
                ],
              ),
            )
            .toList(),
      ),
    );
  }
}

class _LiveLocationMap extends StatefulWidget {
  const _LiveLocationMap({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;

  @override
  State<_LiveLocationMap> createState() => _LiveLocationMapState();
}

class _LiveLocationMapState extends State<_LiveLocationMap> {
  static const double _zoom = 15;
  final MapController _mapController = MapController();

  latlng.LatLng get _position => latlng.LatLng(widget.latitude, widget.longitude);

  @override
  void didUpdateWidget(covariant _LiveLocationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.latitude == widget.latitude &&
        oldWidget.longitude == widget.longitude) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _mapController.move(_position, _zoom);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _position,
            initialZoom: _zoom,
          ),
          children: <Widget>[
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.jeevanrakshak',
            ),
            MarkerLayer(
              markers: <Marker>[
                Marker(
                  point: _position,
                  width: 64,
                  height: 64,
                  child: const _DeviceMarker(),
                ),
              ],
            ),
          ],
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                'ESP32 GPS - Zoom ${_zoom.toStringAsFixed(0)}',
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeviceMarker extends StatelessWidget {
  const _DeviceMarker();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.35),
              ),
            ),
            child: const Text('Patient Device'),
          ),
          const SizedBox(height: 6),
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x33000000),
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
