import 'dart:async';

import 'package:fluttergo_desktop/src/cli/cli_service.dart';

/// Deterministic fake so widget tests never touch the real CLI or disk.
class FakeCliService extends CliService {
  FakeCliService({this.reportJson, this.devicesJson});

  String? reportJson;
  String? devicesJson;

  @override
  Future<(String, String, String)?> probe() async =>
      ('/fake/fluttergo', 'PATH', 'Flutter Go CLI 0.10.0');

  @override
  Future<({int exitCode, String stdout, String stderr})> run(
    List<String> args, {
    Duration timeout = const Duration(seconds: 90),
  }) async {
    if (args.contains('doctor')) {
      return (exitCode: 0, stdout: reportJson ?? _okReport, stderr: '');
    }
    if (args.contains('devices')) {
      return (exitCode: 0, stdout: devicesJson ?? _twoDevices, stderr: '');
    }
    return (exitCode: 0, stdout: '', stderr: '');
  }
}

const _okReport = '''
{"ok":true,"failures":0,"warnings":1,"checks":[
 {"name":"Flutter","ok":true,"optional":false,"detail":"Flutter 3.44.9 • Dart 3.12.2"},
 {"name":"Dart","ok":true,"optional":false,"detail":"Dart SDK version: 3.12.2"},
 {"name":"ADB","ok":true,"optional":false,"detail":"1.0.41 — 1 device(s)"},
 {"name":"Android SDK","ok":true,"optional":false,"detail":"C:\\\\Android\\\\sdk — 2 platforms"},
 {"name":"Java","ok":true,"optional":false,"detail":"openjdk 21.0.12"},
 {"name":"Git","ok":true,"optional":false,"detail":"git version 2.55.0"},
 {"name":"iOS toolchain","ok":false,"optional":true,"detail":"optional — macOS required"}
]}''';

const _twoDevices =
    '{"devices":[{"name":"Pixel 8","id":"emulator-5554","platform":"android • android-arm64","emulator":true},{"name":"Chrome","id":"chrome","platform":"web • web-javascript","emulator":false}]}';
