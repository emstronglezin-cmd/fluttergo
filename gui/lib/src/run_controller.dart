import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'cli/cli_service.dart';
import 'errors.dart';
import 'state.dart';

enum RunStatus { idle, preparing, building, starting, running, stopping, exited, failed }

/// Pilote une session `fluttergo run` et l'expose à tous les écrans.
///
/// Le contrôleur ne devine rien : il démarre le CLI, relaie ses lignes telles
/// quelles et suit les phases réelles annoncées par Flutter (récupération des
/// dépendances, compilation, lancement). Les temps affichés à l'écran
/// proviennent de ce suivi, jamais d'une minuterie décorative.
class RunController extends ChangeNotifier {
  RunController(this.state);

  final AppState state;

  String? projectPath;
  String? projectName;
  bool projectValid = false;
  String? projectError;

  Set<String> selectedDeviceIds = {};
  bool selectAllDevices = true;

  CliRun? run;
  RunStatus status = RunStatus.idle;
  final List<LogEntry> lines = [];
  int? lastExitCode;

  /// Horodatage du démarrage de la session (pour la durée affichée).
  DateTime? startedAt;

  /// Dernière phase détectée dans la sortie du CLI.
  String phase = '';

  bool get isRunning =>
      status == RunStatus.running ||
      status == RunStatus.starting ||
      status == RunStatus.preparing ||
      status == RunStatus.building;

  Duration? get elapsed {
    final start = startedAt;
    if (start == null) return null;
    return DateTime.now().difference(start);
  }

  void selectProject(String path, String? name, bool valid, String? error) {
    projectPath = path;
    projectName = name;
    projectValid = valid;
    projectError = error;
    phase = '';
    notifyListeners();
  }

  /// Cibles réellement sélectionnées (ids), en respectant « tous les appareils ».
  List<String> get targetDeviceIds {
    if (selectAllDevices) {
      return state.usableDevices.map((d) => d.id).toList(growable: false);
    }
    return selectedDeviceIds
        .where((id) => state.usableDevices.any((d) => d.id == id))
        .toList(growable: false);
  }

  Future<void> start() async {
    if (projectPath == null || !projectValid || isRunning) return;

    final args = <String>['run'];
    if (selectAllDevices) {
      args.add('--all');
    } else if (selectedDeviceIds.length == 1) {
      args.add(selectedDeviceIds.first);
    } else if (selectedDeviceIds.length > 1) {
      args.add('--all');
    }

    status = RunStatus.starting;
    phase = 'Démarrage du CLI';
    startedAt = DateTime.now();
    lastExitCode = null;
    lines.clear();
    lines.add(LogEntry(LogLevel.command, 'fluttergo ${args.join(' ')}  ($projectPath)'));
    notifyListeners();

    try {
      run = await state.svc.start(args, workingDirectory: projectPath);
      if (mounted) {
        run!.lines.listen((line) {
          lines.add(LogEntry(_levelOf(line), line));
          _trackPhase(line);
          notifyListeners();
        });
      }
      status = RunStatus.running;
      phase = 'Session active';
      notifyListeners();
      final code = await run!.exitCode;
      lastExitCode = code;
      status = code == 0 ? RunStatus.exited : RunStatus.failed;
      phase = '';
      lines.add(LogEntry(
        code == 0 ? LogLevel.success : LogLevel.error,
        code == 0 ? 'Session terminée.' : 'Session interrompue (code $code).',
      ));
    } catch (e) {
      status = RunStatus.failed;
      phase = '';
      lines.add(LogEntry(LogLevel.error, humanizeError(e, context: 'Démarrage')));
    } finally {
      notifyListeners();
    }
  }

  bool mounted = true;

  /// Suit les phases réelles de Flutter à partir de ses propres messages.
  void _trackPhase(String line) {
    final lower = line.toLowerCase();
    if (lower.contains('running "flutter pub get"') || lower.contains('resolving dependencies')) {
      phase = 'Récupération des dépendances';
      status = RunStatus.preparing;
    } else if (lower.contains('building') || lower.contains('gradle')) {
      phase = 'Compilation';
      status = RunStatus.building;
    } else if (lower.contains('installing build') || lower.contains('syncing files')) {
      phase = 'Installation sur l’appareil';
      status = RunStatus.building;
    } else if (lower.contains('flutter run key commands') || lower.contains('hot reload')) {
      phase = 'Application lancée';
      status = RunStatus.running;
    }
  }

  LogLevel _levelOf(String line) {
    final lower = line.toLowerCase();
    if (lower.contains('error') || lower.contains('exception') || lower.contains('failed')) {
      return LogLevel.error;
    }
    if (lower.contains('warning') || lower.contains('warn')) return LogLevel.warn;
    if (lower.contains('hot reload') || lower.contains('hot restart')) return LogLevel.success;
    return LogLevel.info;
  }

  Future<void> stop() async {
    final r = run;
    if (r == null || !r.isRunning) return;
    status = RunStatus.stopping;
    phase = 'Arrêt en cours';
    notifyListeners();
    state.svc.writeLine(r, 'q'); // arrêt propre demandé par le CLI
    try {
      await r.exitCode.timeout(const Duration(seconds: 8));
    } on TimeoutException {
      await state.svc.stop(r);
    }
  }

  void hotReload() => _sendKey('r', 'Hot Reload');
  void hotRestart() => _sendKey('R', 'Hot Restart');

  void _sendKey(String key, String label) {
    final r = run;
    if (r == null || !r.isRunning) return;
    lines.add(LogEntry(LogLevel.command, '$label → envoyé au CLI'));
    state.svc.writeLine(r, key);
    notifyListeners();
  }

  void clearLines() {
    lines.clear();
    notifyListeners();
  }

  /// Arrêt forcé utilisé à la fermeture de l'application.
  Future<void> shutdown() async {
    final r = run;
    if (r == null || !r.isRunning) return;
    state.svc.writeLine(r, 'q');
    try {
      await r.exitCode.timeout(const Duration(seconds: 3));
    } catch (_) {
      await state.svc.stop(r);
    }
  }

  /// Représente la session sous forme de texte (copie depuis l'écran Console).
  String exportLogs() => const LineSplitter().convert(lines.join('\n')).join('\n');

  @override
  void dispose() {
    mounted = false;
    super.dispose();
  }
}
