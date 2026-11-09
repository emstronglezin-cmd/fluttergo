import 'dart:convert';
import 'dart:io';

import '../environment.dart';

/// Parsed entry from `adb devices -l`.
class AdbDeviceEntry {
  AdbDeviceEntry(this.serial, this.state);

  final String serial;
  final String state;

  /// Wi-Fi devices have a `ip:port` serial; USB serials do not.
  bool get isWireless => serial.contains(':');
}

/// Parses the output of `adb devices -l`.
List<AdbDeviceEntry> parseAdbDevices(String output) {
  final entries = <AdbDeviceEntry>[];
  for (final rawLine in output.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('List of devices')) continue;
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length < 2) continue;
    final serial = parts[0];
    final state = parts[1];
    if (serial == '*' || state == '*') continue; // daemon startup noise
    entries.add(AdbDeviceEntry(serial, state));
  }
  return entries;
}

/// Extracts the wlan0 IPv4 address from
/// `adb shell ip -f inet addr show wlan0`.
String? parseWlanIp(String output) {
  final match = RegExp(r'inet (\d{1,3}(?:\.\d{1,3}){3})').firstMatch(output);
  return match?.group(1);
}

class WifiCommand {
  WifiCommand(this.out, this.err);

  final StringSink out;
  final StringSink err;

  static const defaultPort = '5555';

  Future<int> run(List<String> args) async {
    final adb = findAdb();
    // findAdb() falls back to `adb` on PATH; verify it actually runs so
    // the user gets a clear message instead of confusing adb errors.
    try {
      final probe = await Process.run(adb, ['version'], runInShell: true);
      if (probe.exitCode != 0) {
        err.writeln('adb found but failed (exit ${probe.exitCode}): $adb');
        return 1;
      }
    } on ProcessException {
      err.writeln('adb not found. Install the Android SDK platform-tools or '
          'set FLUTTERGO_ADB / ANDROID_HOME.');
      return 1;
    }
    if (args.isEmpty) return _autoSwitch(adb);
    switch (args.first) {
      case 'connect':
        if (args.length < 2) {
          err.writeln('Usage: fluttergo wifi connect <ip>[:port]');
          return 64;
        }
        return _connect(adb, args[1]);
      case 'pair':
        if (args.length < 2) {
          err.writeln('Usage: fluttergo wifi pair <ip>:<pairing-port>');
          err.writeln('(Android 11+: see Settings > Developer options > '
              'Wireless debugging > Pair device)');
          return 64;
        }
        return _pair(adb, args[1]);
      case 'disconnect':
        return _disconnectAll(adb);
      case 'status':
        return _status(adb);
      default:
        err.writeln('Unknown wifi subcommand: ${args.first}');
        out.writeln('Usage: fluttergo wifi [connect|pair|disconnect|status]');
        return 64;
    }
  }

  /// One command, no cable afterwards:
  /// USB device -> tcpip mode -> connect over Wi-Fi.
  Future<int> _autoSwitch(String adb) async {
    out.writeln('Flutter Go — Wi-Fi mode 🔁');
    out.writeln();

    final entries = await _adbDevices(adb);
    final usbDevices =
        entries.where((d) => !d.isWireless && d.state == 'device').toList();
    if (usbDevices.isEmpty) {
      err.writeln('No USB device found.');
      err.writeln('Plug your phone once via USB for this first-time setup,');
      err.writeln('or use "fluttergo wifi pair <ip>:<port>" (Android 11+) /'
          ' "fluttergo wifi connect <ip>[:5555]".');
      return 1;
    }

    String serial;
    if (usbDevices.length == 1) {
      serial = usbDevices.first.serial;
    } else {
      for (var i = 0; i < usbDevices.length; i++) {
        out.writeln('${i + 1}. ${usbDevices[i].serial}');
      }
      out.write('Select device: ');
      final choice = stdin.readLineSync();
      final index = int.tryParse(choice ?? '') ?? 0;
      if (index < 1 || index > usbDevices.length) {
        err.writeln('Invalid selection.');
        return 1;
      }
      serial = usbDevices[index - 1].serial;
    }

    out.writeln('Switching "$serial" to wireless mode (tcpip $defaultPort)...');
    final tcpipCode = await _runAdb(
      adb,
      ['-s', serial, 'tcpip', defaultPort],
    );
    if (tcpipCode != 0) {
      err.writeln('Failed to enable tcpip mode (exit $tcpipCode).');
      return 1;
    }

    out.writeln('Reading phone IP address...');
    String? ip;
    for (var attempt = 0; attempt < 10; attempt++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      try {
        final result = await Process.run(
          adb,
          ['-s', serial, 'shell', 'ip', '-f', 'inet', 'addr', 'show', 'wlan0'],
          runInShell: true,
          stdoutEncoding: utf8,
        );
        ip = parseWlanIp('${result.stdout}\n${result.stderr}');
        if (ip != null) break;
      } on ProcessException {
        // Device restarting adb daemon in tcpip mode: retry.
      }
    }
    if (ip == null || ip.isEmpty) {
      err.writeln('Could not read the phone Wi-Fi IP address.');
      err.writeln('Make sure the phone is on the same Wi-Fi network as this '
          'computer, then run:');
      err.writeln('  fluttergo wifi connect <phone-ip>:$defaultPort');
      return 1;
    }

    out.writeln('Connecting to $ip:$defaultPort...');
    return _connectWithRetry(adb, '$ip:$defaultPort');
  }

  Future<int> _connect(String adb, String target) async {
    final address =
        target.contains(':') ? target : '$target:$defaultPort';
    out.writeln('Connecting to $address...');
    return _connectWithRetry(adb, address);
  }

  Future<int> _connectWithRetry(String adb, String address) async {
    Object? lastOutput;
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = await _runAdb(adb, ['connect', address], capture: (o) {
        lastOutput = o;
      });
      final text = '${lastOutput ?? ''}';
      if (code == 0 && text.contains('connected')) {
        out.writeln();
        out.writeln('✓ Wireless connection established: $address');
        out.writeln('You can now unplug the USB cable and run: fluttergo run');
        return 0;
      }
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    err.writeln('Could not connect to $address.');
    err.writeln(lastOutput?.toString().trim() ?? '');
    err.writeln('Check that phone and computer are on the same network.');
    return 1;
  }

  /// Android 11+ pairing flow (`adb pair`), interactive.
  Future<int> _pair(String adb, String target) async {
    out.writeln('Starting pairing with $target ...');
    out.writeln('Enter the 6-digit code shown on your phone when asked.');
    final code = await _runAdb(adb, ['pair', target]);
    if (code != 0) {
      err.writeln('Pairing failed (exit $code).');
      return 1;
    }
    out.writeln('✓ Paired. Now run: fluttergo wifi connect '
        '<device-ip>:<debug-port>');
    return 0;
  }

  Future<int> _disconnectAll(String adb) async {
    final entries = await _adbDevices(adb);
    final wireless =
        entries.where((d) => d.isWireless && d.state == 'device').toList();
    if (wireless.isEmpty) {
      out.writeln('No wireless device connected.');
      return 0;
    }
    for (final d in wireless) {
      await _runAdb(adb, ['disconnect', d.serial]);
      out.writeln('Disconnected ${d.serial}');
    }
    return 0;
  }

  Future<int> _status(String adb) async {
    final entries = await _adbDevices(adb);
    if (entries.isEmpty) {
      out.writeln('No adb devices.');
      return 0;
    }
    for (final d in entries) {
      final tag = d.isWireless ? '[wifi]' : '[usb]';
      out.writeln('$tag ${d.serial} (${d.state})');
    }
    return 0;
  }

  Future<List<AdbDeviceEntry>> _adbDevices(String adb) async {
    try {
      final result = await Process.run(
        adb,
        ['devices', '-l'],
        runInShell: true,
        stdoutEncoding: utf8,
      );
      return parseAdbDevices('${result.stdout}\n${result.stderr}');
    } on ProcessException catch (e) {
      err.writeln('Could not run adb: ${e.message}');
      return const [];
    }
  }

  Future<int> _runAdb(
    String adb,
    List<String> args, {
    void Function(String output)? capture,
  }) async {
    try {
      final result = await Process.run(
        adb,
        args,
        runInShell: true,
        stdoutEncoding: utf8,
      );
      capture?.call('${result.stdout}\n${result.stderr}');
      if (result.exitCode != 0) {
        final output = '${result.stdout}\n${result.stderr}'.trim();
        if (output.isNotEmpty) err.writeln(output);
      }
      return result.exitCode;
    } on ProcessException catch (e) {
      err.writeln('Could not run adb: ${e.message}');
      return 1;
    }
  }
}
