import 'dart:io';

import 'package:fluttergo/src/device.dart';
import 'package:fluttergo/src/reconnect.dart';
import 'package:test/test.dart';

void main() {
  DeviceInfo dev(String id) => DeviceInfo(
        name: 'Pixel 7',
        id: id,
        platform: 'android • android',
        emulator: false,
      );

  group('Reconnection.waitForDevice', () {
    test('returns the device immediately when already present', () async {
      final log = StringBuffer();
      final device = await Reconnection.waitForDevice(
        'emulator-5554',
        out: log,
        detector: () async => [dev('emulator-5554')],
        interval: const Duration(milliseconds: 1),
        timeout: const Duration(seconds: 2),
      );
      expect(device, isNotNull);
      expect(device!.id, 'emulator-5554');
    });

    test('finds the device once it reappears after failures', () async {
      final log = StringBuffer();
      var calls = 0;
      final device = await Reconnection.waitForDevice(
        'usb-1234',
        out: log,
        detector: () async {
          calls++;
          if (calls < 3) throw ProcessException('flutter', [], 'boom', 1);
          return [dev('other'), dev('usb-1234')];
        },
        interval: const Duration(milliseconds: 1),
        timeout: const Duration(seconds: 5),
      );
      expect(device, isNotNull);
      expect(device!.id, 'usb-1234');
      expect(calls, 3);
    });

    test('ignores devices with a different id and times out', () async {
      final log = StringBuffer();
      final device = await Reconnection.waitForDevice(
        'usb-gone',
        out: log,
        detector: () async => [dev('emulator-5554')],
        interval: const Duration(milliseconds: 1),
        timeout: const Duration(milliseconds: 50),
      );
      expect(device, isNull);
    });

    test('keeps polling when the detector keeps failing', () async {
      final log = StringBuffer();
      final device = await Reconnection.waitForDevice(
        'usb-1',
        out: log,
        detector: () => Future.error(ProcessException('flutter', [], 'x', 1)),
        interval: const Duration(milliseconds: 1),
        timeout: const Duration(milliseconds: 40),
      );
      expect(device, isNull);
    });
  });
}
