import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'cli/cli_models.dart';
import 'cli/cli_service.dart';
import 'errors.dart';
import 'run_controller.dart';

/// État global de l'application : détection du CLI, dernier rapport de
/// diagnostic, liste des appareils et console d'opérations partagée.
///
/// Aucune valeur n'est simulée : tout ce qui est affiché provient d'un appel
/// réel au CLI (ou, dans les tests, d'un service injecté).
class AppState extends ChangeNotifier {
  AppState({CliService? service}) : svc = service ?? CliService() {
    runController = RunController(this);
    runController.addListener(notifyListeners);
  }

  late final RunController runController;

  final CliService svc;

  /// Intervalle du rafraîchissement automatique des appareils.
  static const devicePollInterval = Duration(seconds: 12);

  // --- Détection du CLI ---
  bool probing = false;
  bool? cliReady; // null = pas encore testé
  String cliPath = '';
  String cliSource = '—';
  String cliVersion = 'non détecté';
  String? cliError;

  // --- Diagnostic ---
  bool doctorRunning = false;
  DoctorReport? doctor;
  DateTime? doctorRanAt;
  String? doctorError;

  // --- Appareils ---
  bool devicesLoading = false;
  List<DeviceEntry> devices = const [];
  String? devicesError;
  DateTime? devicesCheckedAt;
  Timer? _devicePoll;

  // --- Console partagée ---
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

  /// Appareils réellement utilisables (confirmés par adb).
  Iterable<DeviceEntry> get usableDevices => devices.where((d) => d.usable);

  int get unauthorizedCount => devices.where((d) => d.state == 'unauthorized').length;
  int get offlineCount => devices.where((d) => d.state == 'offline').length;

  Future<void> probeCli() async {
    probing = true;
    cliError = null;
    notifyListeners();
    final result = await svc.probe();
    probing = false;
    if (result == null) {
      cliReady = false;
      cliError = 'Aucun exécutable « fluttergo » trouvé dans le PATH, ni dans '
          'l’installation standard (%LOCALAPPDATA%\\Programs\\FlutterGo).';
      log(LogLevel.error, cliError!);
    } else {
      final (path, source, version) = result;
      cliReady = true;
      cliPath = path;
      cliSource = source;
      cliVersion = version;
      log(LogLevel.success, 'CLI détecté — $version (via $source)');
    }
    notifyListeners();
  }

  /// Applique un chemin de CLI choisi manuellement, puis le valide réellement
  /// en interrogeant son `--version`. Retourne `true` si le binaire répond.
  Future<bool> applyManualCliPath(String path) async {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;
    svc.resolved = (trimmed, 'réglage manuel');
    final previous = cliReady;
    cliReady = null;
    notifyListeners();
    final result = await svc.probe();
    if (result == null) {
      svc.resolved = null;
      cliReady = previous;
      log(LogLevel.error, 'Chemin refusé : « $trimmed » ne répond pas à --version.');
      notifyListeners();
      return false;
    }
    final (resolvedPath, source, version) = result;
    cliReady = true;
    cliPath = resolvedPath;
    cliSource = source;
    cliVersion = version;
    cliError = null;
    log(LogLevel.success, 'CLI configuré manuellement — $version');
    notifyListeners();
    return true;
  }

  Future<void> runDoctor({bool verbose = true}) async {
    if (doctorRunning) return;
    doctorRunning = true;
    doctorError = null;
    notifyListeners();
    if (verbose) log(LogLevel.command, 'fluttergo doctor --json');
    try {
      final res = await svc.run(['doctor', '--json'], timeout: const Duration(minutes: 2));
      final parsed = decodeCliJson(res.stdout);
      if (parsed != null) {
        doctor = DoctorReport.fromJson(parsed);
        doctorRanAt = DateTime.now();
        final report = doctor!;
        log(
          report.ok ? LogLevel.success : LogLevel.warn,
          'Diagnostic : ${report.failures} échec(s), ${report.warnings} avertissement(s)',
        );
      } else {
        doctorError = 'Réponse du CLI illisible (JSON attendu).';
        log(LogLevel.error, '$doctorError Sortie reçue : ${res.stdout.trim()}');
      }
    } catch (e) {
      doctorError = humanizeError(e, context: 'Diagnostic');
      log(LogLevel.error, doctorError!);
    } finally {
      doctorRunning = false;
      notifyListeners();
    }
  }

  /// Interroge adb via le CLI. `silent` évite de polluer la console lors des
  /// rafraîchissements automatiques.
  Future<void> refreshDevices({bool silent = false}) async {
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
            .toList(growable: false);
        devicesCheckedAt = DateTime.now();
        if (!silent) {
          log(LogLevel.info, 'Appareils détectés : ${devices.length}');
        }
      } else {
        devices = const [];
        devicesError = res.stderr.trim().isEmpty
            ? 'Réponse inattendue du CLI.'
            : humanizeError(StateError(res.stderr.trim()), context: 'Appareils');
        if (!silent) log(LogLevel.warn, 'devices : $devicesError');
      }
    } catch (e) {
      devices = const [];
      devicesError = humanizeError(e, context: 'Appareils');
      if (!silent) log(LogLevel.error, devicesError!);
    } finally {
      devicesLoading = false;
      notifyListeners();
    }
  }

  /// Démarre/arrête le rafraîchissement périodique des appareils (12 s).
  /// Utilisé par l'écran Appareils pour suivre un branchement/débranchement
  /// sans action manuelle.
  void setDevicePolling(bool enabled) {
    _devicePoll?.cancel();
    _devicePoll = null;
    if (enabled) {
      _devicePoll = Timer.periodic(devicePollInterval, (_) {
        if (!devicesLoading) refreshDevices(silent: true);
      });
    }
  }

  /// Exécute une commande ponctuelle et renvoie sa sortie combinée. Sert aux
  /// actions de correction proposées par le diagnostic.
  Future<({int code, String output})> runOnce(String executable, List<String> args) async {
    log(LogLevel.command, '$executable ${args.join(' ')}');
    try {
      final res = await svc.runProcess(executable, args);
      final output = '${res.stdout}\n${res.stderr}'.trim();
      for (final line in const LineSplitter().convert(output)) {
        if (line.trim().isNotEmpty) log(LogLevel.info, line);
      }
      log(res.code == 0 ? LogLevel.success : LogLevel.warn, '$executable → exit ${res.code}');
      return (code: res.code, output: output);
    } catch (e) {
      final message = humanizeError(e, context: executable);
      log(LogLevel.error, message);
      return (code: -1, output: message);
    }
  }

  @override
  void dispose() {
    _devicePoll?.cancel();
    runController.dispose();
    super.dispose();
  }
}
