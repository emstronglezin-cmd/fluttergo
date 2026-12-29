import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../device.dart';
import '../reconnect.dart';
import '../team.dart';
import 'share.dart' show pickLanIp;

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
    String workingDirectory, {
    void Function(String line)? onStderr,
  }) =>
      FlutterDaemon.spawn(
        ['run', '--machine', '-d', deviceId],
        workingDirectory,
        onStderr: onStderr,
      );

  /// Attaches to an application already running on [deviceId]. When
  /// [deviceId] is null the app is discovered on the local network
  /// (mDNS) — no build is performed, so this works from any OS.
  static Future<FlutterDaemon> attach(
    String? deviceId,
    String workingDirectory, {
    void Function(String line)? onStderr,
  }) =>
      FlutterDaemon.spawn(
        [
          'attach',
          '--machine',
          if (deviceId != null && deviceId.isNotEmpty) ...['-d', deviceId],
        ],
        workingDirectory,
        onStderr: onStderr,
      );

  static Future<FlutterDaemon> spawn(
    List<String> arguments,
    String workingDirectory, {
    void Function(String line)? onStderr,
  }) async {
    final process = await Process.start(
      'flutter',
      arguments,
      workingDirectory: workingDirectory,
      runInShell: true,
    );
    if (onStderr != null) {
      process.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen(onStderr);
    }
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

/// One live daemon session on one device.
class DeviceSession {
  DeviceSession(this.device);

  DeviceInfo device;
  FlutterDaemon? daemon;
  String? appId;
  final done = Completer<void>();
}

/// Parses a comma-separated device selection like "1,3" into valid
/// zero-based indices. Empty input returns null (caller decides default).
List<int>? parseDeviceSelection(String input, int max) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return null;
  final indices = <int>[];
  for (final part in trimmed.split(',')) {
    final n = int.tryParse(part.trim()) ?? 0;
    if (n < 1 || n > max) return const [];
    indices.add(n - 1);
  }
  return indices;
}

class RunCommand {
  RunCommand(this.out, this.err);

  StringSink out;
  StringSink err;

  TeamServer? _teamServer;

  static const reconnectTimeout = Duration(minutes: 5);
  static const _buildTimeout = Duration(minutes: 10);

  final List<DeviceSession> _active = [];
  bool _quitting = false;
  bool _keyboardBound = false;
  Timer? _watcher;
  DateTime _lastReload = DateTime.fromMillisecondsSinceEpoch(0);
  Set<String> _snapshot = {};

  Future<int> run({
    String? deviceIdArg,
    bool allDevices = false,
    bool teamMode = false,
  }) async {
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

    var targets = await _selectTargets(devices, deviceIdArg, allDevices);
    if (targets == null) return 1; // selection error (already reported)

    _listenKeyboard();
    _startWatcher(joinPath2(projectDir, 'lib'));

    if (teamMode) {
      final ok = await _startTeamServer();
      if (!ok) return 1;
    }

    var hardFail = false;
    final monitors = <Future<void>>[];
    // Launch sequentially: each device waits until the previous build
    // finished so Gradle locks never collide.
    for (final device in targets) {
      final session = await _launch(projectDir, device);
      if (session == null) {
        hardFail = true;
        break;
      }
      monitors.add(_monitorLoop(projectDir, session));
    }

    await Future.wait(monitors);
    _watcher?.cancel();
    await _teamServer?.stop();
    return hardFail ? 1 : 0;
  }

  /// Starts the LAN team server and mirrors all session output to it.
  Future<bool> _startTeamServer() async {
    final server = TeamServer(
      projectDir: Directory.current.path,
      onReload: hotReload,
      onRestart: hotRestart,
    );
    if (!await server.start()) {
      err.writeln('Could not start the team server.');
      return false;
    }
    _teamServer = server;
    out = TeeSink(out, server.broadcast);
    err = TeeSink(err, (line) => server.broadcast('[error] $line'));
    final ip = await pickLanIp() ?? '<your-ip>';
    out.writeln();
    out.writeln('👥 TEAM MODE — share your device with the whole team');
    out.writeln('Teammates run:');
    out.writeln('  fluttergo join $ip:${server.port} --token ${server.token}');
    out.writeln('They see live logs, push their lib/** changes and reload '
        'this shared device.');
    out.writeln();
    return true;
  }

  /// Resolves which devices to target. Returns null after printing an
  /// error for invalid selections.
  Future<List<DeviceInfo>?> _selectTargets(
    List<DeviceInfo> devices,
    String? deviceIdArg,
    bool allDevices,
  ) async {
    bool blockedHere(DeviceInfo d) =>
        d.platform.contains('ios') && !Platform.isMacOS;

    if (deviceIdArg != null) {
      final match = devices.where((d) => d.id == deviceIdArg).toList();
      if (match.isEmpty) {
        err.writeln('Device "$deviceIdArg" not found.');
        return null;
      }
      if (blockedHere(match.first)) {
        _printIosBlocked(match.first);
        return null;
      }
      return match;
    }

    if (!allDevices && devices.length == 1) {
      final only = devices.first;
      if (blockedHere(only)) {
        _printIosBlocked(only);
        return null;
      }
      return [only];
    }

    for (var i = 0; i < devices.length; i++) {
      final tag = devices[i].emulator ? ' (emulator)' : '';
      final note = blockedHere(devices[i])
          ? ' — iOS on Windows: skipped'
          : '';
      out.writeln('${i + 1}. ${devices[i].name}$tag$note');
    }

    if (allDevices) {
      return devices.where((d) => !blockedHere(d)).toList();
    }

    out.write('Select device(s) (e.g. 1 or 1,2, empty = all usable): ');
    final choice = stdin.readLineSync() ?? '';
    final parsed = parseDeviceSelection(choice, devices.length);
    if (parsed != null && parsed.isEmpty) {
      err.writeln('Invalid selection.');
      return null;
    }
    final indices =
        parsed ?? List<int>.generate(devices.length, (i) => i);
    final targets = <DeviceInfo>[];
    for (final i in indices) {
      if (blockedHere(devices[i])) {
        out.writeln('Skipped "${devices[i].name}" (iOS build requires '
            'macOS).');
        continue;
      }
      targets.add(devices[i]);
    }
    if (targets.isEmpty) {
      err.writeln('No usable device selected.');
      return null;
    }
    return targets;
  }

  void _printIosBlocked(DeviceInfo device) {
    err.writeln();
    err.writeln('BLOCKED: "${device.name}" is an iOS device.');
    err.writeln('Building/signing a Flutter app for iPhone requires '
        'macOS with Xcode. This cannot be done from Windows.');
    err.writeln('What works from Windows:');
    err.writeln('  - iPhone detection (with iTunes installed): '
        'fluttergo devices');
    err.writeln('  - Android USB/Wi-Fi/emulator: fully supported');
  }

  /// Starts a daemon session for [device] and waits until the app is up
  /// (so heavy builds never overlap between devices).
  /// Returns null on startup failure.
  Future<DeviceSession?> _launch(String projectDir, DeviceInfo device) async {
    if (_quitting) return null;

    out.writeln();
    out.writeln('✓ Device connected: ${device.name}');
    out.writeln('Starting development session...');
    out.writeln();

    final session = DeviceSession(device);
    try {
      session.daemon = await FlutterDaemon.start(device.id, projectDir);
    } on ProcessException catch (e) {
      err.writeln('Failed to start flutter run: ${e.message}');
      return null;
    }

    final started = Completer<void>();
    session.daemon!.events.listen(
      (event) {
        _handleEvent(event, session);
        final name = event['event'];
        if (name == 'app.started' && !started.isCompleted) {
          started.complete();
        }
        if (name == 'daemon.exit' && !session.done.isCompleted) {
          session.done.complete();
        }
      },
      onDone: () {
        if (!started.isCompleted) started.complete();
        if (!session.done.isCompleted) session.done.complete();
      },
      onError: (_) {
        if (!started.isCompleted) started.complete();
        if (!session.done.isCompleted) session.done.complete();
      },
    );

    _active.add(session);

    // Wait for the initial build to finish before launching the next
    // device (Gradle does not support concurrent builds).
    try {
      await started.future.timeout(_buildTimeout, onTimeout: () {
        err.writeln('Warning: "${device.name}" took very long to start.');
      });
    } catch (_) {}

    return session;
  }

  /// Watches one session; when it ends unexpectedly, reconnects that
  /// device and resumes its session. Other devices are unaffected.
  Future<void> _monitorLoop(String projectDir, DeviceSession first) async {
    var current = first;
    while (!_quitting) {
      await current.done.future;
      _active.remove(current);
      if (_quitting) return;

      final back = await Reconnection.waitForDevice(
        current.device.id,
        deviceName: current.device.name,
        out: out,
        timeout: reconnectTimeout,
      );
      if (_quitting) return;
      if (back == null) {
        err.writeln();
        err.writeln('Device "${current.device.name}" did not come back '
            'within ${reconnectTimeout.inMinutes} minutes. '
            'Dropped from session.');
        return;
      }
      current.device = back;
      final relaunched = await _launch(projectDir, back);
      if (relaunched == null) {
        err.writeln('Could not relaunch "${back.name}". Dropped.');
        return;
      }
      current = relaunched;
    }
  }

  bool _isFlutterProject(String dir) {
    if (!Directory(joinPath2(dir, 'lib')).existsSync()) return false;
    final content =
        File(joinPath2(dir, 'pubspec.yaml')).readAsStringSync().toLowerCase();
    return content.contains(RegExp(r'^\s*flutter:', multiLine: true));
  }

  void _handleEvent(Map<String, dynamic> event, DeviceSession session) {
    final name = event['event'] as String?;
    final params = (event['params'] as Map<String, dynamic>?) ?? const {};
    switch (name) {
      case 'app.start':
        session.appId = params['appId'] as String?;
        out.writeln('✓ "${session.device.name}" session started '
            '(appId: ${session.appId})');
      case 'app.started':
        session.appId = params['appId'] as String? ?? session.appId;
        out.writeln('✓ Application running on "${session.device.name}"');
        out.writeln('[r] Hot Reload   [R] Hot Restart   [q] Quit   '
            '(applies to ALL devices)');
      case 'app.log':
        out.writeln('[${session.device.name}] ${params['log']}');
      case 'app.progress':
        final msg = params['message'] as String?;
        if (msg != null && msg.isNotEmpty) out.writeln('… $msg');
      case 'app.reloadRecommended':
        break;
      case 'app.hotReload':
        final ok = (params['details']
                as Map<String, dynamic>?)?['loadedLibraryCount'] ??
            '?';
        final ms = (params['ms'] as num?)?.toStringAsFixed(0) ?? '?';
        out.writeln('⚡ Hot Reload ✓ "${session.device.name}" '
            '(libraries: $ok, ${ms} ms)');
      case 'app.hotRestart':
        out.writeln('🔥 Hot Restart ✓ "${session.device.name}" '
            '(${params['ms']} ms)');
      case 'app.stop':
        out.writeln('Application stopped on "${session.device.name}".');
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
      if (_active.isEmpty || _quitting) return;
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
      // Piped or redirected stdin.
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
    final stopwatch = Stopwatch()..start();
    var any = false;
    for (final session in List.of(_active)) {
      if (session.appId == null || session.daemon == null) continue;
      any = true;
      try {
        await session.daemon!.call('app.restart', {
          'appId': session.appId,
          'fullRestart': false,
        }).timeout(const Duration(seconds: 30));
      } on TimeoutException {
        err.writeln('Hot Reload timed out on "${session.device.name}".');
      } catch (e) {
        err.writeln('Hot Reload failed on "${session.device.name}": $e');
      }
    }
    if (any) {
      stopwatch.stop();
      out.writeln('⚡ Hot Reload ✓ all devices '
              '(${(stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s)');
    }
  }

  Future<void> hotRestart() async {
    final stopwatch = Stopwatch()..start();
    var any = false;
    for (final session in List.of(_active)) {
      if (session.appId == null || session.daemon == null) continue;
      any = true;
      try {
        await session.daemon!.call('app.restart', {'appId': session.appId})
            .timeout(const Duration(seconds: 90));
      } catch (e) {
        err.writeln('Hot Restart failed on "${session.device.name}": $e');
      }
    }
    if (any) {
      stopwatch.stop();
      out.writeln('🔥 Hot Restart ✓ all devices '
              '(${(stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(2)}s)');
    }
  }

  Future<void> quit() async {
    out.writeln();
    out.writeln('Stopping all sessions...');
    _quitting = true;
    _watcher?.cancel();
    for (final session in List.of(_active)) {
      await session.daemon?.stop();
    }
    await _teamServer?.stop();
    exit(0);
  }
}

String joinPath2(String a, String b) => '$a${Platform.pathSeparator}$b';

class SetEquality {
  const SetEquality();

  bool equals(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);
}
