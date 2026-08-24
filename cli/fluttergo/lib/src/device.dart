import 'dart:convert';
import 'dart:io';

class DeviceInfo {
  DeviceInfo({
    required this.name,
    required this.id,
    required this.platform,
    required this.emulator,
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

Future<List<DeviceInfo>> detectDevices() async {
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
