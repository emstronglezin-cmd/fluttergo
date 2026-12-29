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

  group('parseAdbDeviceDetails', () {
    test('captures state and model, skips daemon noise', () {
      const input = '''
List of devices attached
R58N1234ABC         unauthorized product:oriole model:Pixel_6 device:oriole
192.168.1.42:5555   device product:oriole model:Pixel_6 device:oriole
emulator-5554       offline
* daemon started successfully *
''';
      final entries = parseAdbDeviceDetails(input);
      expect(entries, hasLength(3));
      expect(entries[0].serial, 'R58N1234ABC');
      expect(entries[0].state, 'unauthorized');
      expect(entries[0].model, 'Pixel 6');
      expect(entries[1].isWireless, isTrue);
      expect(entries[2].state, 'offline');
    });

    test('model stays null when adb prints no product info', () {
      final entries = parseAdbDeviceDetails('emulator-5554\toffline\n');
      expect(entries.single.model, isNull);
    });
  });

  group('mergeDeviceLists', () {
    DeviceInfo f(String id) =>
        DeviceInfo(name: 'X', id: id, platform: 'android • android', emulator: false);

    test('annotates flutter devices with the adb state', () {
      final merged = mergeDeviceLists(
        [f('R58N1234ABC')],
        [AdbDeviceDetail('R58N1234ABC', 'unauthorized', model: 'Pixel 6')],
      );
      expect(merged.single.state, 'unauthorized');
      expect(merged.single.source, 'flutter');
    });

    test('surfaces adb-only unauthorized device invisible to flutter', () {
      final merged = mergeDeviceLists(
        [],
        [AdbDeviceDetail('R58N1', 'unauthorized', model: 'Pixel 6')],
      );
      expect(merged.single.id, 'R58N1');
      expect(merged.single.state, 'unauthorized');
      expect(merged.single.name, contains('Pixel 6'));
    });

    test('keeps default state when adb knows nothing', () {
      final merged = mergeDeviceLists([f('abc-123')], []);
      expect(merged.single.state, 'device');
    });
  });
}
