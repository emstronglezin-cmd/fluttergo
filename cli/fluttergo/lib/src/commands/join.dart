import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Simple JSON HTTP helpers on top of dart:io's HttpClient.
class TeamClient {
  TeamClient(this.host, this.token);

  final String host; // ip:port
  final String token;

  Uri _uri(String path, [Map<String, String>? query]) {
    final q = (query == null || query.isEmpty) ? '' : '?${Uri(queryParameters: query).query}';
    return Uri.parse('http://$host$path$q');
  }

  Future<Map<String, dynamic>?> getStatus() async {
    try {
      final request = await HttpClient().getUrl(_uri('/status'));
      final response = await request.close();
      if (response.statusCode != 200) return null;
      return jsonDecode(await response.transform(utf8.decoder).join())
          as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _post(String path,
      {String? queryPath, String? body}) async {
    try {
      final request = await HttpClient().postUrl(_uri(path,
          queryPath == null ? null : {'path': queryPath}));
      request.headers.set('x-token', token);
      if (body != null) {
        request.headers.contentType = ContentType.text;
        request.write(body);
      }
      final response = await request.close();
      await response.drain<void>();
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> pushFile(String relPath, String content) =>
      _post('/push', queryPath: relPath, body: content);

  Future<bool> reload() => _post('/reload');

  Future<bool> restart() => _post('/restart');

  bool cancelRequested = false;

  void cancelEvents() => cancelRequested = true;

  /// Connects to the SSE log stream; [onLine] is called for every line.
  /// Reconnects automatically until [cancelEvents] is called.
  Future<void> listenEvents(void Function(String) onLine) async {
    Future<void> connect() async {
      try {
        final request =
            await HttpClient().getUrl(_uri('/events', {'token': token}));
        request.headers.set('x-token', token);
        request.headers.set('accept', 'text/event-stream');
        final response = await request.close();
        await response
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .forEach((line) {
          if (line.startsWith('data: ')) {
            try {
              onLine(jsonDecode(line.substring(6)) as String);
            } on FormatException {
              // ignore keep-alive noise
            }
          }
        });
        if (!cancelRequested) {
          Future.delayed(const Duration(seconds: 2), connect);
        }
      } catch (_) {
        if (!cancelRequested) {
          Future.delayed(const Duration(seconds: 2), connect);
        }
      }
    }

    unawaited(connect());
  }
}

/// Watches a local lib/ directory and reports changed files.
class LocalLibWatcher {
  LocalLibWatcher(this.libDir) {
    // Prime the baseline so the first scanChanges() reports only files
    // that change AFTER startup (previously every file was reported).
    _snapshot = _scan();
  }

  final Directory libDir;
  Set<String> _snapshot = {};

  List<String> scanChanges() {
    final current = _scan();
    final changed = <String>[];
    for (final entry in current) {
      if (!_snapshot.contains(entry)) changed.add(entry);
    }
    _snapshot = current;
    return changed.map(relPathOf).toList();
  }

  String relPathOf(String absoluteWithMtime) {
    final idx = absoluteWithMtime.lastIndexOf('|');
    final abs = absoluteWithMtime.substring(0, idx);
    final root = libDir.parent.path.endsWith(Platform.pathSeparator)
        ? libDir.parent.path
        : '${libDir.parent.path}${Platform.pathSeparator}';
    return abs.replaceFirst(root, '').replaceAll(Platform.pathSeparator, '/');
  }

  Set<String> _scan() {
    final set = <String>{};
    if (!libDir.existsSync()) return set;
    for (final entity
        in libDir.listSync(recursive: true, followLinks: false)) {
      if (entity is File && entity.path.endsWith('.dart')) {
        set.add(
            '${entity.path}|${entity.lastModifiedSync().millisecondsSinceEpoch}');
      }
    }
    return set;
  }
}

class JoinCommand {
  JoinCommand(this.out, this.err);

  final StringSink out;
  final StringSink err;

  static const watchInterval = Duration(milliseconds: 800);

  Future<int> run(List<String> args) async {
    final positional =
        args.where((a) => !a.startsWith('-') && !a.contains('=')).toList();
    if (positional.isEmpty) {
      err.writeln(
          'Usage: fluttergo join <host-ip>:<port> [--token TOKEN] [--watch]');
      return 64;
    }
    var hostArg = positional.first;
    if (!hostArg.contains(':')) hostArg = '$hostArg:8511';

    var token = '';
    for (final a in args) {
      if (a.startsWith('--token=')) token = a.substring(8);
      if (a == '--token' && args.length > args.indexOf(a) + 1) {
        token = args[args.indexOf(a) + 1];
      }
    }
    if (token.isEmpty) {
      out.write('Team token: ');
      token = stdin.readLineSync() ?? '';
    }

    final client = TeamClient(hostArg, token);
    final status = await client.getStatus();
    if (status == null) {
      err.writeln('Could not reach team host at $hostArg.');
      return 1;
    }
    if ((status['service'] ?? '') != 'fluttergo-team') {
      err.writeln('$hostArg is not a fluttergo team host.');
      return 1;
    }

    out.writeln('Flutter Go 🚀 — TEAM JOIN');
    out.writeln('Host: $hostArg');
    out.writeln('Project: ${status['project']}');
    out.writeln();

    client.listenEvents((line) => out.writeln(line));
    out.writeln('✓ Connected to the shared device session. '
        '[r] Reload  [R] Restart  [q] Quit');
    if (!args.contains('--watch')) {
      out.writeln('(add --watch to auto-push your local lib/ changes)');
    }
    out.writeln();

    final watching = args.contains('--watch');
    LocalLibWatcher? watcher;
    Timer? timer;
    if (watching) {
      final libDir = Directory(joinPath(Directory.current.path, 'lib'));
      if (!libDir.existsSync()) {
        err.writeln('No lib/ directory here; --watch disabled.');
      } else {
        watcher = LocalLibWatcher(libDir);
        timer = Timer.periodic(watchInterval, (_) async {
          final changed = watcher!.scanChanges();
          if (changed.isEmpty) return;
          for (final rel in changed) {
            final file = File(joinAll([Directory.current.path, ...rel.split('/')]));
            if (!file.existsSync()) continue;
            final ok = await client.pushFile(rel, file.readAsStringSync());
            out.writeln(ok
                ? '⇪ pushed $rel → hot reload sent to shared device'
                : '✗ failed to push $rel');
          }
        });
      }
    }

    final done = Completer<void>();
    try {
      stdin.echoMode = false;
      stdin.lineMode = false;
    } on StdinException {
      // Non-interactive stdin.
    }
    late final StreamSubscription<List<int>> sub;
    sub = stdin.listen((data) async {
      for (final byte in data) {
        switch (String.fromCharCode(byte)) {
          case 'r':
            out.writeln(await client.reload()
                ? '⚡ Hot Reload requested'
                : '✗ reload failed');
          case 'R':
            out.writeln(await client.restart()
                ? '🔥 Hot Restart requested'
                : '✗ restart failed');
          case 'q':
            done.complete();
            return;
        }
      }
    }, onDone: done.complete);

    await done.future;
    await sub.cancel();
    timer?.cancel();
    client.cancelEvents();
    out.writeln();
    out.writeln('Left the team session.');
    return 0;
  }
}

String joinPath(String a, String b) => '$a${Platform.pathSeparator}$b';

String joinAll(List<String> parts) => parts.join(Platform.pathSeparator);
