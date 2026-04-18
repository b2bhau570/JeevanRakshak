import 'package:intl/intl.dart';

import '../models/app_models.dart';

class AppFormatters {
  const AppFormatters._();

  static final DateFormat dateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat time = DateFormat('hh:mm a');
  static final DateFormat day = DateFormat('dd MMM yyyy');
  static final DateFormat shortDay = DateFormat('dd MMM');

  static String roleSubtitle(UserRole role) => '${role.label} Dashboard';

  static String doubleFixed(num value, [int decimals = 1]) =>
      value.toStringAsFixed(decimals);

  static String statusForHeartRate(double bpm) {
    if (bpm == 0) {
      return 'No data';
    }
    if (bpm < 60) {
      return 'Low';
    }
    if (bpm > 100) {
      return 'High';
    }
    return 'Normal';
  }

  static String statusForSpo2(double spo2) {
    if (spo2 == 0) {
      return 'No data';
    }
    if (spo2 < 95) {
      return 'Low';
    }
    return 'Normal';
  }

  static String statusForTemperature(double value) {
    if (value == 0) {
      return 'No data';
    }
    if (value >= 38) {
      return 'High';
    }
    if (value < 35.8) {
      return 'Low';
    }
    return 'Normal';
  }
}
