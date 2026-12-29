import 'package:flutter_test/flutter_test.dart';
import 'package:fluttergo_desktop/src/cli/cli_models.dart';

void main() {
  group('decodeCliJson', () {
    test('decodes clean JSON', () {
      final map = decodeCliJson('{"ok":true,"checks":[]}');
      expect(map, isNotNull);
      expect(map!['ok'], isTrue);
    });

    test('skips non-JSON noise before the object', () {
      final map = decodeCliJson('Some log line\n{"ok":false,"checks":[]}');
      expect(map, isNotNull);
      expect(map!['ok'], isFalse);
    });

    test('returns null on garbage', () {
      expect(decodeCliJson('not json at all'), isNull);
    });
  });

  group('DoctorReport.fromJson', () {
    test('parses checks with severities', () {
      final report = DoctorReport.fromJson({
        'ok': false,
        'failures': 1,
        'warnings': 1,
        'checks': [
          {'name': 'Flutter', 'ok': true, 'optional': false, 'detail': 'ok'},
          {'name': 'iOS', 'ok': false, 'optional': true, 'detail': 'warn'},
          {'name': 'ADB', 'ok': false, 'optional': false, 'detail': 'missing'},
        ],
      });
      expect(report.checks, hasLength(3));
      expect(report.failures, 1);
      expect(report.warnings, 1);
      expect(report.checks[1].severity, CheckSeverity.warning);
      expect(report.checks[2].severity, CheckSeverity.failure);
    });
  });

  group('DeviceEntry', () {
    test('parses name/id/platform/emulator', () {
      final d = DeviceEntry.fromJson({'name': 'Pixel 8', 'id': 'emulator-5554', 'platform': 'android', 'emulator': true});
      expect(d.name, 'Pixel 8');
      expect(d.emulator, isTrue);
    });
  });
}
