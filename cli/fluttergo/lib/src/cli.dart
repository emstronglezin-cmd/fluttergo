import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'commands/attach.dart';
import 'commands/devices.dart';
import 'commands/doctor.dart';
import 'commands/join.dart';
import 'commands/run.dart';
import 'commands/share.dart';
import 'commands/wifi.dart';
import 'version.dart';

class FlutterGoCli {
  FlutterGoCli(this.out, this.err, this.input);

  final StringSink out;
  final StringSink err;
  final Stdin? input;

  Future<int> run(List<String> args) async {
    if (args.isEmpty) {
      _printUsage();
      return 0;
    }

    final command = args.first;
    switch (command) {
      case '--help':
      case '-h':
      case 'help':
        _printUsage();
        return 0;
      case '--version':
      case 'version':
        out.writeln('Flutter Go CLI $flutterGoVersion');
        return 0;
      case 'doctor':
        return DoctorCommand(out, err)
            .run(json: args.skip(1).contains('--json'));
      case 'devices':
        return DevicesCommand(out, err)
            .run(json: args.skip(1).contains('--json'));
      case 'run':
        final rest = args.skip(1).where((a) => !a.startsWith('-')).toList();
        return RunCommand(out, err).run(
          allDevices: args.contains('--all'),
          deviceIdArg: rest.isEmpty ? null : rest.first,
        );
      case 'host':
        final rest = args.skip(1).where((a) => !a.startsWith('-')).toList();
        return RunCommand(out, err).run(
          allDevices: args.contains('--all'),
          deviceIdArg: rest.isEmpty ? null : rest.first,
          teamMode: true,
        );
      case 'join':
        return JoinCommand(out, err).run(args.skip(1).toList());
      case 'attach':
        final rest = args.skip(1).where((a) => !a.startsWith('-')).toList();
        return AttachCommand(out, err).run(
          deviceIdArg: rest.isEmpty ? null : rest.first,
        );
      case 'wifi':
        final rest = args.skip(1).toList();
        return WifiCommand(out, err).run(rest);
      case 'share':
        return ShareCommand(out, err).run(
          noBuild: args.contains('--no-build'),
        );
      default:
        err.writeln('Unknown command: $command');
        _printUsage();
        return 64;
    }
  }

  void _printUsage() {
    out.writeln('''
Flutter Go 🚀

Usage: fluttergo <command>

Commands:
  doctor     Check the development environment (Flutter, Dart, Android SDK, ADB, Java)
  devices    List connected devices and emulators
  run        Run a Flutter project on one or more devices with Hot Reload
             run [--all]           target every usable device at once
             run <deviceId>        target a specific device
             (interactive: pick "1" or "1,2" for multi-device)
  wifi       Wireless connection to a phone, no cable needed
             wifi                  first-time setup from USB (tcpip mode)
             wifi connect <ip>     connect to a phone on the same network
             wifi pair <ip:port>   Android 11+ wireless debugging pairing
             wifi status           show usb/wireless adb devices
             wifi disconnect       disconnect all wireless devices
  share      Build a debug APK and show a QR code: scan it on your phone
             to download and install the app (Expo Go style)
             share [--no-build]    reuse the last built APK
  host       Team mode: run on a shared device and let teammates join it
  join       Join a team session: fluttergo join <ip>:<port> --token TOKEN
             join <host> --token T --watch   auto-push your lib/ changes
  attach     Connect to an app ALREADY RUNNING on a device (no build).
             The daily Windows -> iPhone loop after a one-time macOS
             install: attach            auto-discover on the network
             attach <deviceId>    target a specific device
  help       Show this help
''');
  }
}

/// Runs a process and returns its exit code. Output lines are forwarded to
/// [onLine] as they arrive.
Future<Process> spawn(
  String executable,
  List<String> arguments, {
  required StringSink out,
  required StringSink err,
  void Function(String line)? onStdout,
  void Function(String line)? onStderr,
}) async {
  try {
    final process = await Process.start(
      executable,
      arguments,
      runInShell: true,
    );
    process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
      onStdout?.call(line);
    });
    process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) {
      onStderr?.call(line);
    });
    return process;
  } on ProcessException catch (e) {
    err.writeln('Failed to start "$executable": ${e.message}');
    rethrow;
  }
}
