import 'dart:convert';
import 'dart:io';

import '../device.dart';

class DevicesCommand {
  DevicesCommand(this.out, this.err);

  final StringSink out;
  final StringSink err;

  /// [json] prints {"devices": [{"name","id","platform","emulator"}]} and
  /// exits 0 even when the list is empty (GUI shows the empty state).
  Future<int> run({bool json = false}) async {
    if (!json) {
      out.writeln('Flutter Go 📱 devices');
      out.writeln();
    }

    try {
      final devices = await detectDevices();
      if (json) {
        final payload = {
          'devices': devices
              .map((d) => {
                    'name': d.name,
                    'id': d.id,
                    'platform': d.platform,
                    'emulator': d.emulator,
                    'state': d.state,
                  })
              .toList(),
        };
        out.writeln(jsonEncode(payload));
        return 0;
      }
      if (devices.isEmpty) {
        out.writeln('No devices found.');
        return 1;
      }
      for (var i = 0; i < devices.length; i++) {
        final d = devices[i];
        var note = '';
        if (d.platform.contains('ios') && !Platform.isMacOS) {
          note = '  [detection only — build requires macOS]';
        }
        final tag = d.emulator ? ' (emulator)' : '';
        final stateTag = d.state == 'device' ? '' : '  [adb: ${d.state}]';
        out.writeln('${i + 1}. ${d.name}$tag  [${d.id}]  '
            '${d.platform}$note$stateTag');
      }
      return 0;
    } on ProcessException catch (e) {
      if (json) {
        out.writeln(jsonEncode({'devices': const [], 'error': e.message}));
        return 0;
      }
      err.writeln('flutter devices failed: ${e.message}');
      return 1;
    }
  }
}
