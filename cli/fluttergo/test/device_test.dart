import 'package:fluttergo/src/device.dart';
import 'package:test/test.dart';

void main() {
  group('parseFlutterDevicesJson', () {
    test('parses a clean JSON array', () {
      const input =
          '[{"name":"Pixel 7","id":"emulator-5554","platformType":"android",'
          '"targetPlatform":"android","emulator":true}]';
      final devices = parseFlutterDevicesJson(input);
      expect(devices, hasLength(1));
      expect(devices.first.name, 'Pixel 7');
      expect(devices.first.id, 'emulator-5554');
      expect(devices.first.emulator, isTrue);
    });

    test('parses JSON surrounded by log noise', () {
      const input = 'some log line\n'
          '[{"name":"iPhone","id":"1","platformType":"ios"}]\n'
          'trailing log';
      final devices = parseFlutterDevicesJson(input);
      expect(devices, hasLength(1));
      expect(devices.first.platform, contains('ios'));
    });

    test('returns empty on invalid input', () {
      expect(parseFlutterDevicesJson('not json'), isEmpty);
      expect(parseFlutterDevicesJson(''), isEmpty);
    });
  });
}
