import 'dart:convert';

/// Result of a single `fluttergo doctor` check (parsed from `doctor --json`).
class DoctorCheck {
  DoctorCheck({
    required this.name,
    required this.ok,
    required this.optional,
    required this.detail,
  });

  final String name;
  final bool ok;
  final bool optional;
  final String detail;

  /// green = ok, amber = optional warning, red = required failure
  CheckSeverity get severity =>
      ok ? CheckSeverity.ok : (optional ? CheckSeverity.warning : CheckSeverity.failure);
}

enum CheckSeverity { ok, warning, failure }

class DoctorReport {
  DoctorReport({required this.ok, required this.checks});

  final bool ok;
  final List<DoctorCheck> checks;

  int get failures => checks.where((c) => !c.ok && !c.optional).length;
  int get warnings => checks.where((c) => !c.ok && c.optional).length;

  factory DoctorReport.fromJson(Map<String, dynamic> json) {
    final raw = (json['checks'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>();
    return DoctorReport(
      ok: json['ok'] == true,
      checks: raw
          .map((c) => DoctorCheck(
                name: c['name'] as String? ?? '?',
                ok: c['ok'] == true,
                optional: c['optional'] == true,
                detail: c['detail'] as String? ?? '',
              ))
          .toList(),
    );
  }
}

/// Comment un appareil est relié au poste. Déduit de l'identifiant publié par
/// adb / flutter : un identifiant `ip:port` est une connexion réseau, un
/// identifiant `emulator-NNNN` un émulateur, le reste un câble USB.
enum DeviceTransport { usb, wireless, emulator, web, unknown }

/// One device entry from `fluttergo devices --json`.
class DeviceEntry {
  DeviceEntry({
    required this.name,
    required this.id,
    required this.platform,
    required this.emulator,
    this.state = 'device',
    this.source = 'flutter',
  });

  final String name;
  final String id;
  final String platform;
  final bool emulator;

  /// adb state: 'device' (autorisado), 'unauthorized', 'offline'...
  final String state;

  /// Detector that produced the entry ('flutter' | 'adb').
  final String source;

  /// Transport réel, déduit de l'identifiant (aucune supposition sur l'état).
  DeviceTransport get transport {
    if (platform.startsWith('web')) return DeviceTransport.web;
    if (emulator || id.startsWith('emulator-')) return DeviceTransport.emulator;
    if (RegExp(r'^\d{1,3}(\.\d{1,3}){3}:\d+$').hasMatch(id)) {
      return DeviceTransport.wireless;
    }
    if (id.contains(':')) return DeviceTransport.wireless;
    return DeviceTransport.usb;
  }

  /// `true` si adb confirme l'appareil comme utilisable (et non autorisé ou
  /// hors ligne) : seul cet état autorise un lancement.
  bool get usable => state == 'device';

  String get transportLabel => switch (transport) {
        DeviceTransport.usb => 'USB',
        DeviceTransport.wireless => 'Wi-Fi',
        DeviceTransport.emulator => 'Émulateur',
        DeviceTransport.web => 'Navigateur',
        DeviceTransport.unknown => 'Inconnu',
      };

  factory DeviceEntry.fromJson(Map<String, dynamic> json) => DeviceEntry(
        name: json['name'] as String? ?? '?',
        id: json['id'] as String? ?? '',
        platform: json['platform'] as String? ?? '',
        emulator: json['emulator'] == true,
        state: json['state'] as String? ?? 'device',
        source: json['source'] as String? ?? 'flutter',
      );
}

/// Decodes the stdout of a `--json` CLI command. Returns null if the output
/// is not valid JSON (caller falls back to showing the raw output as logs).
Map<String, dynamic>? decodeCliJson(String stdout) {
  final start = stdout.indexOf('{');
  if (start == -1) return null;
  try {
    return jsonDecode(stdout.substring(start).trim()) as Map<String, dynamic>;
  } on FormatException {
    return null;
  }
}
