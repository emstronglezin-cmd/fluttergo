import 'dart:async';

import 'device.dart';

/// Waits for a device to come back after an unexpected disconnection.
///
/// Polls `flutter devices` until [deviceId] reappears, or [timeout] expires.
/// The device detector is injectable for testing.
class Reconnection {
  Reconnection._();

  static Future<DeviceInfo?> waitForDevice(
    String deviceId, {
    required StringSink out,
    String? deviceName,
    Future<List<DeviceInfo>> Function()? detector,
    Duration timeout = const Duration(minutes: 5),
    Duration interval = const Duration(seconds: 2),
  }) async {
    final detect = detector ?? detectDevices;
    final deadline = DateTime.now().add(timeout);
    var attempts = 0;

    out.writeln();
    out.writeln('⚠ Session interrupted${deviceName == null ? '' : ' ($deviceName)'}.');
    out.writeln('Reconnection mode: plug the device back in or wait...');
    out.writeln('(Ctrl+C to abort)');

    while (DateTime.now().isBefore(deadline)) {
      attempts++;
      try {
        final devices = await detect();
        for (final d in devices) {
          if (d.id == deviceId) {
            out.writeln('✓ Device back online: ${d.name}');
            return d;
          }
        }
      } catch (_) {
        // `flutter devices` can transiently fail right after a USB
        // disconnect (adb restarting). Keep polling.
      }

      if (attempts % 10 == 0) {
        final remaining = deadline.difference(DateTime.now());
        out.writeln('… still waiting for "$deviceId" '
            '(${remaining.inMinutes} min left)');
      }
      await Future<void>.delayed(interval);
    }
    return null;
  }
}
