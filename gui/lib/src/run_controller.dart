import 'dart:async';

import 'package:flutter/foundation.dart';

import 'cli/cli_service.dart';
import 'state.dart';

enum RunStatus { idle, starting, running, stopping, exited, failed }

/// Owns the `fluttergo run` session so the Projet and Exécution screens
/// stay in sync. Lives on [AppState] for the whole app lifetime.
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

  bool get isRunning => status == RunStatus.running || status == RunStatus.starting;

  void selectProject(String path, String? name, bool valid, String? error) {
    projectPath = path;
    projectName = name;
    projectValid = valid;
    projectError = error;
    notifyListeners();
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
    lines.clear();
    lines.add(LogEntry(LogLevel.command, 'fluttergo ${args.join(' ')}  ($projectPath)'));
    notifyListeners();

    try {
      run = await state.svc.start(args, workingDirectory: projectPath);
      run!.lines.listen((l) {
        lines.add(LogEntry(LogLevel.info, l));
        notifyListeners();
      });
      status = RunStatus.running;
      notifyListeners();
      final code = await run!.exitCode;
      lastExitCode = code;
      status = code == 0 ? RunStatus.exited : RunStatus.failed;
      lines.add(LogEntry(
          code == 0 ? LogLevel.success : LogLevel.error, 'Session terminée (exit $code).'));
      notifyListeners();
    } catch (e) {
      status = RunStatus.failed;
      lines.add(LogEntry(LogLevel.error, '$e'));
      notifyListeners();
    }
  }

  Future<void> stop() async {
    final r = run;
    if (r == null || !r.isRunning) return;
    status = RunStatus.stopping;
    notifyListeners();
    state.svc.writeLine(r, 'q'); // graceful stop honoured by the CLI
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
}
