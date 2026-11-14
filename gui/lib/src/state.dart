import 'package:flutter/foundation.dart';

import 'cli/cli_models.dart';
import 'cli/cli_service.dart';
import 'run_controller.dart';

/// Global application state: CLI detection, doctor report, device list,
/// and the shared operation console.
class AppState extends ChangeNotifier {
  AppState({CliService? service}) : svc = service ?? CliService() {
    runController = RunController(this);
    // Forward run-session changes so the tree rebuilds on hotkey/status events.
    runController.addListener(notifyListeners);
  }

  late final RunController runController;

  final CliService svc;

  // --- CLI detection ---
  bool probing = false;
  bool? cliReady; // null = not probed yet
  String cliPath = '';
  String cliSource = '—';
  String cliVersion = 'non détecté';
  String? cliError;

  // --- Doctor ---
  bool doctorRunning = false;
  DoctorReport? doctor;

  // --- Devices ---
  bool devicesLoading = false;
  List<DeviceEntry> devices = const [];
  String? devicesError;

  // --- Shared console ---
  final List<LogEntry> logs = [];

  void log(LogLevel level, String message) {
    logs.add(LogEntry(level, message));
    if (logs.length > 500) logs.removeRange(0, logs.length - 500);
    notifyListeners();
  }

  void clearLogs() {
    logs.clear();
    notifyListeners();
  }

  Future<void> probeCli() async {
    probing = true;
    cliError = null;
    notifyListeners();
    final r = await svc.probe();
    probing = false;
    if (r == null) {
      cliReady = false;
      cliError = 'Exécutable fluttergo introuvable. Installez Flutter Go '
          '(installateur Windows) ou indiquez le chemin dans Paramètres.';
      log(LogLevel.error, cliError!);
    } else {
      cliReady = true;
      cliPath = r.$1;
      cliSource = r.$2;
      cliVersion = r.$3;
      log(LogLevel.success, 'CLI détecté : $cliVersion ($cliSource)');
    }
    notifyListeners();
  }

  Future<void> runDoctor({bool verbose = true}) async {
    if (doctorRunning) return;
    doctorRunning = true;
    notifyListeners();
    if (verbose) log(LogLevel.command, 'fluttergo doctor --json');
    try {
      final res = await svc.run(['doctor', '--json'], timeout: const Duration(minutes: 2));
      final parsed = decodeCliJson(res.stdout);
      if (parsed != null) {
        doctor = DoctorReport.fromJson(parsed);
        final d = doctor!;
        log(d.ok ? LogLevel.success : LogLevel.warn,
            'Diagnostic : ${d.failures} échec(s), ${d.warnings} avertissement(s)');
      } else {
        log(LogLevel.error, 'Sortie doctor non JSON : ${res.stdout.trim()}');
      }
    } catch (e) {
      cliReady = false;
      log(LogLevel.error, 'doctor : $e');
    } finally {
      doctorRunning = false;
      notifyListeners();
    }
  }

  Future<void> refreshDevices() async {
    if (devicesLoading) return;
    devicesLoading = true;
    devicesError = null;
    notifyListeners();
    try {
      final res = await svc.run(['devices', '--json'], timeout: const Duration(minutes: 1));
      final parsed = decodeCliJson(res.stdout);
      if (parsed != null) {
        devicesError = parsed['error'] as String?;
        devices = ((parsed['devices'] as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(DeviceEntry.fromJson)
            .toList();
        log(LogLevel.info, 'Appareils détectés : ${devices.length}');
      } else {
        devices = const [];
        devicesError = res.stderr.trim().isEmpty ? 'Sortie inattendue du CLI' : res.stderr.trim();
        log(LogLevel.warn, 'devices : $devicesError');
      }
    } catch (e) {
      devices = const [];
      devicesError = '$e';
      log(LogLevel.error, 'devices : $e');
    } finally {
      devicesLoading = false;
      notifyListeners();
    }
  }
}
