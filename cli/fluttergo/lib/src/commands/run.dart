import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../device.dart';
import '../reconnect.dart';

/// Minimal client for the `flutter run --machine` daemon protocol.
class FlutterDaemon {
  FlutterDaemon(this._process);

  final Process _process;
  final _events = StreamController<Map<String, dynamic>>.broadcast();
  var _nextId = 0;
  final _pending = <int, Completer<dynamic>>{};

  Stream<Map<String, dynamic>> get events => _events.stream;

  static Future<FlutterDaemon> start(
    String deviceId,
    String workingDirectory,
  ) async {
    final process = await Process.start(
      'flutter',
      ['run', '--machine', '-d', deviceId],
      workingDirectory: workingDirectory,
      runInShell: true,
    );
    final daemon = FlutterDaemon(process);
    unawaited(daemon._listen());
    return daemon;
  }

  Future<void> _listen() async {
    await for (final line in _process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())) {
      final trimmed = line.trim();
      if (trimmed.isEmpty ||
          (!trimmed.startsWith('{') && !trimmed.startsWith('['))) {
        continue;
      }
      Object? decoded;
      try {
        decoded = jsonDecode(trimmed);
      } on FormatException {
        continue;
      }
      if (decoded is! Map<String, dynamic>) continue;
      final message = decoded;
      if (message.containsKey('id') && _pending.containsKey(message['id'])) {
        _pending.remove(message['id'])!.complete(message['result']);
      } else if (message.containsKey('event')) {
        _events.add(message);
      }
    }
    _events.close();
  }

  Future<dynamic> call(String method, [Map<String, dynamic>? params]) {
    final id = ++_nextId;
    final completer = Completer<dynamic>();
    _pending[id] = completer;
    _process.stdin.writeln(jsonEncode({
      'id': id,
      'method': method,
      if (params != null) 'params': params,
    }));
    return completer.future.timeout(const Duration(minutes: 5));
  }

  void sendRaw(String line) => _process.stdin.writeln(line);

  Future<void> stop() async {
    try {
      await call('daemon.shutdown');
    } catch (_) {}
    _process.kill();
  }
}

class RunCommand {
  RunCommand(this.out, this.err);

  final StringSink out;
  final StringSink err;

  static const reconnectTimeout = Duration(minutes: 5);

  FlutterDaemon? _daemon;
  String? appId;
  Timer? _watcher;
  DateTime _lastReload = DateTime.fromMillisecondsSinceEpoch(0);
  Set<String> _snapshot = {};
  bool _keyboardBound = false;

  Future<int> run({String? deviceIdArg}) async {
    final projectDir = Directory.current.path;
    if (!File(joinPath2(projectDir, 'pubspec.yaml')).existsSync()) {
      err.writeln('No pubspec.yaml found. Run inside a Flutter project.');
      return 1;
    }
    if (!_isFlutterProject(projectDir)) {
      err.writeln('pubspec.yaml found but this does not look like a '
          'Flutter project (missing "flutter:" section or lib/ directory).');
      return 1;
    }

    out.writeln('Flutter Go 🚀');
    out.writeln();
    out.writeln('Project: ${projectDir.split(Platform.pathSeparator).last}');

    List<DeviceInfo> devices;
    try {
      devices = await detectDevices();
    } on ProcessException {
      err.writeln('Could not detect devices (flutter devices failed).');
      return 1;
    }
    if (devices.isEmpty) {
      err.writeln('No devices found.');
      return 1;
    }

    DeviceInfo device;
    if (deviceIdArg != null) {
      final match = devices.where((d) => d.id == deviceIdArg);
      if (match.isEmpty) {
        err.writeln('Device "$deviceIdArg" not found.');
        return 1;
      }
      device = match.first;
    } else {
      for (var i = 0; i < devices.length; i++) {
        final tag = devices[i].emulator ? ' (emulator)' : '';
        out.writeln('${i + 1}. ${devices[i].name}$tag');
      }
      out.write('Select device: ');
      final choice = stdin.readLineSync();
      final index = int.tryParse(choice ?? '') ?? 0;
      if (index < 1 || index > devices.length) {
        err.writeln('Invalid selection.');
        return 1;
      }
      device = devices[index - 1];
    }

    if (device.platform.contains('ios') && !Platform.isMacOS) {
      err.writeln();
      err.writeln('BLOCKED: "${device.name}" is an iOS device.');
      err.writeln('Building/signing a Flutter app for iPhone requires '
          'macOS with Xcode. This cannot be done from Windows.');
      err.writeln('What works from Windows:');
      err.writeln('  - iPhone detection (with iTunes installed): '
          'fluttergo devices');
      err.writeln('  - Android USB/Wi-Fi/emulator: fully supported');
      return 3;
    }

    _listenKeyboard();

    // Main loop: run a session; when it ends unexpectedly (device
    // unplugged, adb restart, crash), enter reconnection mode and resume
    // automatically once the same device comes back (Phase 5).
    while (true) {
      final code = await _runSession(projectDir, device);
      if (code != 0) return code;

      final back = await Reconnection.waitForDevice(
        device.id,
        deviceName: device.name,
        out: out,
        timeout: reconnectTimeout,
      );
      if (back == null) {
        err.writeln();
        err.writeln('Device "${device.name}" did not come back within '
            '${reconnectTimeout.inMinutes} minutes. Session closed.');
        return 4;
      }
      device = back;
      out.writeln('Restarting development session...');
      out.writeln();
    }
  }

  /// Runs one daemon session until the daemon exits or its event stream
  /// closes. Returns a non-zero code only for hard startup failures.
  Future<int> _runSession(String projectDir, DeviceInfo device) async {
    appId = null;

    out.writeln();
    out.writeln('✓ Device connected: ${device.name}');
    out.writeln('Starting development session...');
    out.writeln();

    try {
      _daemon = await FlutterDaemon.start(device.id, projectDir);
    } on ProcessException catch (e) {
      err.writeln('Failed to start flutter run: ${e.message}');
      return 1;
    }

    final sessionDone = Completer<void>();
    late final StreamSubscription<Map<String, dynamic>> sub;
    sub = _daemon!.events.listen(
      (event) {
        _handleEvent(event);
        if (event['event'] == 'daemon.exit' && !sessionDone.isCompleted) {
          sessionDone.complete();
        }
      },
      onDone: () {
        if (!sessionDone.isCompleted) sessionDone.complete();
      },
      onError: (_) {
        if (!sessionDone.isCompleted) sessionDone.complete();
      },
    );

    _startWatcher(joinPath2(projectDir, 'lib'));

    await sessionDone.future;
    await sub.cancel();
    _watcher?.cancel();
    await _daemon?.stop();
    _daemon = null;
    return 0;
  }

  bool _isFlutterProject(String dir) {
    if (!Directory(joinPath2(dir, 'lib')).existsSync()) return false;
    final content =
        File(joinPath2(dir, 'pubspec.yaml')).readAsStringSync().toLowerCase();
    return content.contains(RegExp(r'^\s*flutter:', multiLine: true));
  }

  void _handleEvent(Map<String, dynamic> event) {
    final name = event['event'] as String?;
    final params = (event['params'] as Map<String, dynamic>?) ?? const {};
    switch (name) {
      case 'app.start':
        appId = params['appId'] as String?;
        out.writeln('✓ Development session started (appId: $appId)');
      case 'app.started':
        appId = params['appId'] as String? ?? appId;
        out.writeln('✓ Application running');
        out.writeln();
        out.writeln('[r] Hot Reload   [R] Hot Restart   [q] Quit');
        out.writeln('Watching files... (auto-reconnect enabled)');
        out.writeln();
      case 'app.log':
        out.writeln(params['log']);
      case 'app.progress':
        final msg = params['message'] as String?;
        if (msg != null && msg.isNotEmpty) out.writeln('… $msg');
      case 'app.reloadRecommended' when appId != null:
        // Handled by the watcher; nothing to do here.
        break;
      case 'app.hotReload':
        final ok = (params['details']
                as Map<String, dynamic>?)?['loadedLibraryCount'] ??
            '?';
        final ms = (params['ms'] as num?)?.toStringAsFixed(0) ?? '?';
        out.writeln('⚡ Hot Reload ✓ updated libraries: $ok (${ms} ms)');
      case 'app.hotRestart':
        out.writeln('🔥 Hot Restart done (${params['ms']} ms)');
      case 'app.stop':
        out.writeln('Application stopped.');
      case 'daemon.log':
        final log = params['log'];
        if (log is Map<String, dynamic> && log['level'] == 'error') {
          err.writeln('${log['message']}');
        }
    }
  }

  void _startWatcher(String dir) {
    _snapshot = _scanDartFiles(dir);
    _watcher?.cancel();
    _watcher = Timer.periodic(const Duration(milliseconds: 800), (_) async {
      if (_daemon == null) return;
      final current = _scanDartFiles(dir);
      final changed = !const SetEquality().equals(current, _snapshot);
      if (!changed) return;
      final now = DateTime.now();
      _snapshot = current;
      if (now.difference(_lastReload) < const Duration(milliseconds: 600)) {
        return; // debounce
      }
      _lastReload = now;
      await hotReload();
    });
  }

  Set<String> _scanDartFiles(String dir) {
    final set = <String>{};
    if (!Directory(dir).existsSync()) return set;
    for (final entity in Directory(dir)
        .listSync(recursive: true, followLinks: false)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        set.add('${entity.path}|${entity.lastModifiedSync().millisecondsSinceEpoch}');
      }
    }
    return set;
  }

  void _listenKeyboard() {
    if (_keyboardBound) return;
    _keyboardBound = true;
    try {
      stdin.echoMode = false;
      stdin.lineMode = false;
    } on StdinException {
      // Piped or redirected stdin: read line-based commands instead.
    }
    stdin.listen((data) {
      for (final byte in data) {
        final key = String.fromCharCode(byte);
        switch (key) {
          case 'r':
            hotReload();
          case 'R':
            hotRestart();
          case 'q':
            quit();
            return;
        }
      }
    });
  }

  Future<void> hotReload() async {
    if (_daemon == null || appId == null) return;
    final stopwatch = Stopwatch()..start();
    try {
      await _daemon!.call('app.restart', {
        'appId': appId,
        'fullRestart': false,
      }).timeout(const Duration(seconds: 30));
      stopwatch.stop();
      out.writeln('⚡ Hot Reload ✓ updated in ${(stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s');
    } on TimeoutException {
      err.writeln('Hot Reload timed out.');
    } catch (e) {
      err.writeln('Hot Reload failed: $e');
    }
  }

  Future<void> hotRestart() async {
    if (_daemon == null || appId == null) return;
    final stopwatch = Stopwatch()..start();
    try {
      await _daemon!.call('app.restart', {'appId': appId})
          .timeout(const Duration(seconds: 90));
      stopwatch.stop();
      out.writeln('🔥 Hot Restart ✓ completed in ${(stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s');
    } catch (e) {
      err.writeln('Hot Restart failed: $e');
    }
  }

  Future<void> quit() async {
    out.writeln();
    out.writeln('Stopping session...');
    _watcher?.cancel();
    await _daemon?.stop();
    exit(0);
  }
}

String joinPath2(String a, String b) => '$a${Platform.pathSeparator}$b';

class SetEquality {
  const SetEquality();

  bool equals(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);
}
