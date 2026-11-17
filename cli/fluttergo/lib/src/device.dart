import 'dart:convert';
import 'dart:io';

import 'environment.dart';

class DeviceInfo {
  DeviceInfo({
    required this.name,
    required this.id,
    required this.platform,
    required this.emulator,
    this.state = 'device',
    this.source = 'flutter',
  });

  factory DeviceInfo.fromJson(Map<String, dynamic> json) => DeviceInfo(
        name: json['name'] as String? ?? 'unknown',
        id: json['id'] as String? ?? '',
        platform:
            '${json['platformType'] ?? '?'} • ${json['targetPlatform'] ?? '?'}',
        emulator: json['emulator'] as bool? ?? false,
      );

  final String name;
  final String id;
  final String platform;
  final bool emulator;

  /// adb state: 'device' (authorized), 'unauthorized', 'offline' — or any
  /// state reported by `adb devices`. Defaults to 'device' (assume OK when
  /// adb gives no contrary signal or is unavailable).
  final String state;

  /// Which detector produced this entry ('flutter' or 'adb').
  final String source;

  bool get authorized => state == 'device';
}

/// Detail parsed from one `adb devices -l` line (model included when adb prints it).
class AdbDeviceDetail {
  AdbDeviceDetail(this.serial, this.state, {this.model});

  final String serial;
  final String state;
  final String? model;

  bool get isWireless => serial.contains(':');
}

/// Parses `adb devices -l` including the model when printed.
/// (Separate from commands/wifi.dart `parseAdbDevices`: this one keeps the
/// raw model for friendlier listings.)
List<AdbDeviceDetail> parseAdbDeviceDetails(String output) {
  final entries = <AdbDeviceDetail>[];
  for (final rawLine in output.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty || line.startsWith('List of devices')) {
      continue;
    }
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length < 2) {
      continue;
    }
    final serial = parts[0];
    final state = parts[1];
    if (serial == '*' || state == '*') {
      continue; // adb daemon startup noise
    }
    final modelMatch = RegExp(r'model:(\S+)').firstMatch(line);
    final model = modelMatch?.group(1)?.replaceAll('_', ' ');
    entries.add(AdbDeviceDetail(serial, state, model: model));
  }
  return entries;
}

/// Merges flutter device list with adb details:
/// - flutter entries get their adb `state` when serials match;
/// - adb entries invisible to flutter (typically unauthorized/offline)
///   are appended so the user SEES them with an explanation instead of
///   "no devices found".
/// Pure function — unit-testable.
List<DeviceInfo> mergeDeviceLists(
  List<DeviceInfo> flutter,
  List<AdbDeviceDetail> adb,
) {
  final bySerial = {for (final e in adb) e.serial: e};
  final merged = <DeviceInfo>[];
  final seen = <String>{};

  for (final d in flutter) {
    final adbEntry = bySerial[d.id];
    seen.add(d.id);
    merged.add(DeviceInfo(
      name: d.name,
      id: d.id,
      platform: d.platform,
      emulator: d.emulator,
      state: adbEntry?.state ?? d.state,
      source: d.source,
    ));
  }

  for (final entry in adb) {
    if (seen.contains(entry.serial)) continue;
    if (entry.state == 'device' && flutter.isNotEmpty) {
      // flutter usually lists authorized Android devices; avoid duplicates.
      continue;
    }
    final name = entry.model != null && entry.model!.isNotEmpty
        ? 'Android ${entry.model}'
        : 'Appareil Android ${entry.serial}';
    merged.add(DeviceInfo(
      name: name,
      id: entry.serial,
      platform: 'android • android',
      emulator: entry.serial.startsWith('emulator-'),
      state: entry.state,
      source: 'adb',
    ));
  }
  return merged;
}

/// Parses the JSON array printed by `flutter devices --machine`.
/// The tool may print non-JSON lines around it, so we scan for the array.
List<DeviceInfo> parseFlutterDevicesJson(String output) {
  final text = output.trim();
  final start = text.indexOf('[');
  final end = text.lastIndexOf(']');
  if (start == -1 || end == -1 || end <= start) return const [];
  try {
    final list = jsonDecode(text.substring(start, end + 1)) as List<dynamic>;
    return list
        .whereType<Map<String, dynamic>>()
        .map(DeviceInfo.fromJson)
        .toList();
  } on FormatException {
    return const [];
  }
}

Future<List<DeviceInfo>> _flutterDevices() async {
  final result = await Process.run(
    'flutter',
    ['devices', '--machine'],
    runInShell: true,
    stdoutEncoding: utf8,
  );
  if (result.exitCode != 0) {
    throw ProcessException(
      'flutter',
      ['devices', '--machine'],
      'exit code ${result.exitCode}',
      result.exitCode,
    );
  }
  return parseFlutterDevicesJson('${result.stdout}');
}

Future<List<AdbDeviceDetail>> _adbDevices() async {
  try {
    final adb = findAdb();
    final result = await Process.run(
      adb,
      ['devices', '-l'],
      runInShell: true,
      stdoutEncoding: utf8,
    );
    if (result.exitCode != 0) return const [];
    return parseAdbDeviceDetails('${result.stdout}\n${result.stderr}');
  } on ProcessException {
    return const []; // adb absent — detection degrades gracefully
  }
}

Future<List<DeviceInfo>> detectDevices() async {
  Object? flutterError;
  var flutter = <DeviceInfo>[];
  try {
    flutter = await _flutterDevices();
  } on ProcessException catch (e) {
    flutterError = e;
  }

  final adb = await _adbDevices();
  final merged = mergeDeviceLists(flutter, adb);

  // If flutter failed but adb still sees something, show it (with its state)
  // rather than pretending nothing is attached.
  if (flutterError != null && merged.isEmpty) {
    throw ProcessException(
      'flutter',
      ['devices', '--machine'],
      (flutterError as ProcessException).message,
      (flutterError as ProcessException).errorCode,
    );
  }
  return merged;
}
