import 'package:flutter_test/flutter_test.dart';
import 'package:jeevan_rakshak/core/models/app_models.dart';
import 'package:jeevan_rakshak/core/utils/app_formatters.dart';

void main() {
  group('AppFormatters', () {
    test('maps health thresholds to readable statuses', () {
      expect(AppFormatters.statusForHeartRate(55), 'Low');
      expect(AppFormatters.statusForHeartRate(76), 'Normal');
      expect(AppFormatters.statusForHeartRate(101), 'High');

      expect(AppFormatters.statusForSpo2(93), 'Low');
      expect(AppFormatters.statusForSpo2(98), 'Normal');

      expect(AppFormatters.statusForTemperature(35.0), 'Low');
      expect(AppFormatters.statusForTemperature(36.7), 'Normal');
      expect(AppFormatters.statusForTemperature(38.4), 'High');
    });

    test('parses user roles from backend values', () {
      expect(UserRole.fromValue('admin'), UserRole.admin);
      expect(UserRole.fromValue('doctor'), UserRole.doctor);
      expect(UserRole.fromValue('patient'), UserRole.patient);
      expect(UserRole.fromValue('unknown'), UserRole.patient);
    });
  });
}
