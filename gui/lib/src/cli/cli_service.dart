import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Severity of a line coming from the CLI (drives console colors).
enum LogLevel { info, warn, error, success, command }

class LogEntry {
  LogEntry(this.level, this.message);
  final LogLevel level;
  final String message;
}

/// One finished (or still-running) CLI invocation.
class CliRun {
  CliRun(this.process);

  final Process process;
  final _linesController = StreamController<String>.broadcast();
  final _done = Completer<int>();

  /// Flux de lignes stdout/stderr du processus CLI.
  Stream<String> get lines => _linesController.stream;
  Future<int> get exitCode => _done.future;
  bool get isRunning => !_done.isCompleted;

  /// Delivered when the process has exited (value = exit code).
  void _finish(int code) {
    if (!_done.isCompleted) _done.complete(code);
    if (!_linesController.isClosed) _linesController.close();
  }
}

/// Locates and runs the real `fluttergo` executable.
class CliService {
  CliService({String? explicitPath}) : _explicit = explicitPath;

  final String? _explicit;

  /// Last known location resolution (path, source label).
  (String path, String source)? resolved;

  /// Resolves the CLI path: explicit override → FLUTTERGO_CLI env →
  /// PATH lookup → per-user default install dir (Windows).
  static (String, String)? _resolve(String? explicit) {
    final candidates = <(String, String)>[];
    if (explicit != null && explicit.isNotEmpty) {
      candidates.add((explicit, 'réglage manuel'));
    }
    final env = Platform.environment['FLUTTERGO_CLI'];
    if (env != null && env.isNotEmpty) candidates.add((env, 'FLUTTERGO_CLI'));

    final pathVar = Platform.environment['PATH'] ?? '';
    final exe = Platform.isWindows ? 'fluttergo.exe' : 'fluttergo';
    for (final dir in pathVar.split(Platform.isWindows ? ';' : ':')) {
      if (dir.trim().isEmpty) continue;
      candidates.add(('${dir.trim()}${Platform.pathSeparator}$exe', 'PATH'));
    }
    if (Platform.isWindows) {
      final local = Platform.environment['LOCALAPPDATA'];
      if (local != null) {
        candidates.add(('$local${Platform.pathSeparator}Programs${Platform.pathSeparator}FlutterGo${Platform.pathSeparator}$exe',
            'installation standard'));
      }
    } else {
      final home = Platform.environment['HOME'] ?? '';
      candidates.add(('$home/.pub-cache/bin/fluttergo', 'dart pub global'));
      candidates.add(('$home/.local/bin/fluttergo', '~/.local/bin'));
    }

    for (final (path, source) in candidates) {
      if (File(path).existsSync()) return (path, source);
    }
    return null;
  }

  /// Resolves and probes `--version`. Returns null when unusable.
  Future<(String, String, String)?> probe() async {
    final found = _resolve(_explicit);
    if (found == null) return null;
    final (path, source) = found;
    try {
      final res = await Process.run(path, ['--version'],
          stdoutEncoding: utf8, stderrEncoding: utf8).timeout(
        const Duration(seconds: 10),
      );
      if (res.exitCode != 0) return null;
      resolved = (path, source);
      return (path, source, (res.stdout as String).trim());
    } catch (_) {
      return null;
    }
  }

  /// One-shot command (doctor/devices/--version…).
  Future<({int exitCode, String stdout, String stderr})> run(
    List<String> args, {
    Duration timeout = const Duration(seconds: 90),
  }) async {
    final probeRes = await _ensureResolved();
    final path = probeRes ?? (throw StateError('Flutter Go CLI introuvable'));
    final res = await Process.run(path, args,
            stdoutEncoding: utf8, stderrEncoding: utf8)
        .timeout(timeout, onTimeout: () =>
            throw TimeoutException('fluttergo ${args.join(' ')} : délai dépassé'));
    return (exitCode: res.exitCode, stdout: res.stdout as String, stderr: res.stderr as String);
  }

  Future<String?> _ensureResolved() async {
    if (resolved != null) return resolved!.$1;
    final r = await probe();
    return r?.$1;
  }

  /// Runs an arbitrary executable (adb, flutter, powershell…) once and
  /// returns its exit code and output. Used by the corrective actions the
  /// diagnostic proposes; never builds a shell string.
  Future<({int code, String stdout, String stderr})> runProcess(
    String executable,
    List<String> args, {
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final result = await Process.run(executable, args,
            stdoutEncoding: utf8, stderrEncoding: utf8)
        .timeout(timeout, onTimeout: () {
      throw TimeoutException('$executable ${args.join(' ')} : délai dépassé');
    });
    return (
      code: result.exitCode,
      stdout: (result.stdout as String?) ?? '',
      stderr: (result.stderr as String?) ?? '',
    );
  }

  /// Long-running command (run/host/join/share…). Returns the CliRun whose
  /// [CliRun.lines] stream emits combined stdout+stderr lines.
  Future<CliRun> start(List<String> args, {String? workingDirectory}) async {
    final path = await _ensureResolved();
    if (path == null) {
      throw StateError('Flutter Go CLI introuvable — installez Flutter Go ou configurez son chemin dans Paramètres.');
    }
    final process = await Process.start(path, args,
        workingDirectory: workingDirectory, runInShell: false);
    final run = CliRun(process);
    void emit(String l) {
      if (!run._linesController.isClosed) run._linesController.add(l);
    }
    process.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(emit);
    process.stderr.transform(utf8.decoder).transform(const LineSplitter()).listen(emit);
    unawaited(process.exitCode.then(run._finish));
    return run;
  }

  /// Write one line to a running process's stdin (hotkeys `r`/`R`/`q`, tokens, codes).
  void writeLine(CliRun run, String line) {
    try {
      run.process.stdin.writeln(line);
    } catch (_) {/* process already gone */}
  }

  Future<void> stop(CliRun run) async {
    if (!run.isRunning) return;
    try {
      run.process.kill(); // SIGTERM — the CLI handles q/interrupt cleanup
    } catch (_) {/* ignore */}
  }
}
