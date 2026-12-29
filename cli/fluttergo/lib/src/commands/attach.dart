import 'dart:async';
import 'dart:io';

import '../device.dart' show DeviceInfo, detectDevices;
import 'run.dart' show FlutterDaemon, joinPath2, parseDeviceSelection, SetEquality;

/// Builds the arguments of the underlying `flutter attach` invocation.
/// Exposed for tests.
List<String> buildAttachArgs({String? deviceId}) => [
      'attach',
      '--machine',
      if (deviceId != null && deviceId.isNotEmpty) ...['-d', deviceId],
    ];

/// Extracts a Dart VM Service URI (ws:// / http(s)://) from a log line,
/// e.g. "A Dart VM Service on iPhone is available at: http://127.0.0.1:8080/abc=/"
/// Exposed for tests and future direct-VM fallbacks.
String? parseVmServiceUri(String line) =>
    RegExp(r'(wss?://[^\s\]]+|https?://[^\s\]]+)').firstMatch(line)?.group(1);

/// `fluttergo attach` — connects to an application ALREADY RUNNING on a
/// device (typically installed once from macOS) and drives Hot Reload /
/// Hot Restart over the local network. No build, no Xcode: this is the
/// daily Windows → iPhone loop.
class AttachCommand {
  AttachCommand(this.out, this.err);

  final StringSink out;
  final StringSink err;

  static const _waitBeforeRetry = Duration(seconds: 5);
  static const _ackTimeout = Duration(seconds: 25);
  static const _reloadTimeout = Duration(seconds: 30);
  static const _restartTimeout = Duration(seconds: 90);

  FlutterDaemon? _daemon;
  String? _appId;
  bool _quitting = false;
  Timer? _watcher;
  DateTime _lastReload = DateTime.fromMillisecondsSinceEpoch(0);
  Set<String> _snapshot = {};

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

    out.writeln();
    out.writeln('Flutter Go 📡 ATTACH MODE');
    out.writeln('Connects to an application already running on a device '
        '(e.g. installed');
    out.writeln('on your iPhone from macOS). No build is performed — Hot '
        'Reload works');
    out.writeln('over the local network, straight from Windows.');
    out.writeln();

    List<DeviceInfo> devices = const [];
    try {
      devices = await detectDevices();
    } on ProcessException {
      err.writeln('Could not run `flutter devices`. Is Flutter installed?');
      return 1;
    }

    var targetId = deviceIdArg;
    if (targetId == null) {
      targetId = devices.isEmpty ? null : await _selectDevice(devices);
      if (_quitting) return 0;
    } else if (devices.isNotEmpty &&
        !devices.any((d) => d.id == deviceIdArg || d.name == deviceIdArg)) {
      out.writeln('Note: "$deviceIdArg" is not in the device list right '
          'now; trying anyway.');
    }
    _listenKeyboard();
    _startWatcher(joinPath2(projectDir, 'lib'));

    while (!_quitting) {
      final connected = await _attachOnce(projectDir, targetId);
      if (_quitting) break;
      if (connected) {
        out.writeln();
        out.writeln('Connection lost. Waiting for the app to come back…');
      } else {
        out.writeln();
        out.writeln('Not attached yet. Is the app running on the phone? '
            'Same Wi-Fi as this PC?');
      }
      out.writeln('(reattaching in ${_waitBeforeRetry.inSeconds}s — [q] to '
          'quit)');
      final deadline = DateTime.now().add(_waitBeforeRetry);
      while (DateTime.now().isBefore(deadline) && !_quitting) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (!_quitting) {
        out.writeln();
        out.writeln(targetId == null
            ? '🔍 Reattaching (network discovery)…'
            : '🔍 Reattaching to "$targetId"…');
      }
    }

    _watcher?.cancel();
    await _daemon?.stop();
    return 0;
  }

  /// Starts one `flutter attach --machine` process and waits until the
  /// app responds. Returns true once attached; the session keeps running
  /// in [_daemon] until it exits or [quit] is called.
  Future<bool> _attachOnce(String projectDir, String? targetId) async {
    _appId = null;
    FlutterDaemon daemon;
    try {
      daemon = await FlutterDaemon.attach(targetId, projectDir,
          onStderr: (line) {
        if (line.trim().isNotEmpty) err.writeln(line.trim());
      });
    } on ProcessException catch (e) {
      err.writeln('Failed to start flutter attach: ${e.message}');
      return false;
    }
    _daemon = daemon;

    final started = Completer<bool>();
    final sub = daemon.events.listen((event) {
      _handleEvent(event, started);
    }, onDone: () {
      if (!started.isCompleted) started.complete(false);
    }, onError: (_) {
      if (!started.isCompleted) started.complete(false);
    });

    final ok = await started.future.timeout(_ackTimeout, onTimeout: () {
      return false;
    });
    unawaited(sub.cancel());

    if (!ok || _quitting) {
      await daemon.stop();
      if (_daemon == daemon) _daemon = null;
      return false;
    }

    // Session stays alive until the daemon exits.
    await daemon.events.drain();
    return true;
  }

  void _handleEvent(Map<String, dynamic> event, Completer<bool> started) {
    final name = event['event'] as String?;
    final params = (event['params'] as Map<String, dynamic>?) ?? const {};
    switch (name) {
      case 'app.start':
        _appId = params['appId'] as String?;
      case 'app.started':
        _appId = params['appId'] as String? ?? _appId;
        if (!started.isCompleted) started.complete(true);
        out.writeln();
        out.writeln('✓ Attached! Hot Reload is live.');
        out.writeln('[r] Hot Reload   [R] Hot Restart   [q] Quit   '
            '(auto-reload on save is active)');
      case 'app.log':
        final log = params['log'];
        if (log is Map<String, dynamic>) {
          out.writeln('${log['log']}');
        } else if (log != null) {
          out.writeln('[app] $log');
        }
      case 'app.progress':
        final msg = params['message'] as String?;
        if (msg != null && msg.isNotEmpty) out.writeln('… $msg');
      case 'app.hotReload':
        final libs = (params['details']
                as Map<String, dynamic>?)?['loadedLibraryCount'] ??
            '?';
        final ms = (params['ms'] as num?)?.toStringAsFixed(0) ?? '?';
        out.writeln('⚡ Hot Reload ✓ (libraries: $libs, $ms ms)');
      case 'app.hotRestart':
        out.writeln('🔥 Hot Restart ✓ (${params['ms']} ms)');
      case 'app.stop':
        out.writeln('Application stopped.');
      case 'daemon.log':
        final log = params['log'];
        if (log is Map<String, dynamic> && log['level'] == 'error') {
          err.writeln('${log['message']}');
        }
      case 'daemon.exit':
        if (!started.isCompleted) started.complete(false);
    }
  }

  Future<String?> _selectDevice(List<DeviceInfo> devices) async {
    while (!_quitting) {
      out.writeln('Devices:');
      for (var i = 0; i < devices.length; i++) {
        final tag = devices[i].emulator ? ' (emulator)' : '';
        out.writeln('  ${i + 1}. ${devices[i].name} — '
            '${devices[i].platform}$tag');
      }
      out.writeln('  A. Auto-discover on the local network (mDNS)');
      out.write('Select device (number, empty = auto-discover): ');
      final line = stdin.readLineSync()?.trim() ?? '';
      if (_quitting) return null;
      if (line.isEmpty || line.toLowerCase() == 'a') return null;
      final parsed = parseDeviceSelection(line, devices.length);
      if (parsed != null && parsed.length == 1) {
        return devices[parsed.first].id;
      }
      out.writeln('Invalid selection, try again.');
    }
    return null;
  }

  bool _isFlutterProject(String dir) {
    if (!Directory(joinPath2(dir, 'lib')).existsSync()) return false;
    final content =
        File(joinPath2(dir, 'pubspec.yaml')).readAsStringSync().toLowerCase();
    return content.contains(RegExp(r'^\s*flutter:', multiLine: true));
  }

  void _startWatcher(String dir) {
    _snapshot = _scanDartFiles(dir);
    _watcher?.cancel();
    _watcher = Timer.periodic(const Duration(milliseconds: 800), (_) async {
      if (_daemon == null || _quitting) return;
      final current = _scanDartFiles(dir);
      final changed = !const SetEquality().equals(current, _snapshot);
      if (!changed) return;
      final now = DateTime.now();
      _snapshot = current;
      if (now.difference(_lastReload) < const Duration(milliseconds: 600)) {
        return; // debounce
      }
      _lastReload = now;
      await hotReload(auto: true);
    });
  }

  Set<String> _scanDartFiles(String dir) {
    final set = <String>{};
    if (!Directory(dir).existsSync()) return set;
    for (final entity in Directory(dir)
        .listSync(recursive: true, followLinks: false)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        set.add(
            '${entity.path}|${entity.lastModifiedSync().millisecondsSinceEpoch}');
      }
    }
    return set;
  }

  void _listenKeyboard() {
    try {
      stdin.echoMode = false;
      stdin.lineMode = false;
    } on StdinException {
      // Piped or redirected stdin.
    }
    stdin.listen((data) {
      for (final byte in data) {
        switch (String.fromCharCode(byte)) {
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

  Future<void> hotReload({bool auto = false}) async {
    final daemon = _daemon;
    if (daemon == null || _appId == null) {
      if (!auto) err.writeln('Not attached yet.');
      return;
    }
    try {
      await daemon.call('app.restart', {
        'appId': _appId,
        'fullRestart': false,
      }).timeout(_reloadTimeout);
    } on TimeoutException {
      err.writeln('Hot Reload timed out.');
    } catch (e) {
      err.writeln('Hot Reload failed: $e');
    }
  }

  Future<void> hotRestart() async {
    final daemon = _daemon;
    if (daemon == null || _appId == null) {
      err.writeln('Not attached yet.');
      return;
    }
    try {
      await daemon
          .call('app.restart', {'appId': _appId}).timeout(_restartTimeout);
    } catch (e) {
      err.writeln('Hot Restart failed: $e');
    }
  }

  Future<void> quit() async {
    out.writeln();
    out.writeln('Detaching...');
    _quitting = true;
    _watcher?.cancel();
    await _daemon?.stop();
    exit(0);
  }
}
