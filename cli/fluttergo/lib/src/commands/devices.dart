import 'dart:io';

import '../device.dart';

class DevicesCommand {
  DevicesCommand(this.out, this.err);

  final StringSink out;
  final StringSink err;

  Future<int> run() async {
    out.writeln('Flutter Go 📱 devices');
    out.writeln();

    try {
      final devices = await detectDevices();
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
        out.writeln('${i + 1}. ${d.name}$tag  [${d.id}]  '
            '${d.platform}$note');
      }
      return 0;
    } on ProcessException catch (e) {
      err.writeln('flutter devices failed: ${e.message}');
      return 1;
    }
  }
}
