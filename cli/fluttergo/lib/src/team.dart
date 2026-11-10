import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// Validates and normalizes a teammate-provided relative file path.
/// Only files inside `lib/` are accepted; traversal is rejected.
/// Returns a platform-safe relative path, or null.
String? sanitizeLibPath(String raw) {
  final norm = raw.replaceAll('\\', '/');
  if (!norm.startsWith('lib/')) return null;
  final parts = norm
      .split('/')
      .where((p) => p.isNotEmpty && p != '.')
      .toList();
  if (parts.length < 2) return null;
  if (parts.any((p) => p == '..')) return null;
  return parts.join(Platform.pathSeparator);
}

String generateToken() {
  final rnd = Random.secure();
  final bytes = List<int>.generate(12, (_) => rnd.nextInt(256));
  return base64Url.encode(bytes).replaceAll('=', '');
}

/// A StringSink that forwards everything to a primary sink AND a tap.
/// Used to mirror session output to teammates (SSE).
class TeeSink implements StringSink {
  TeeSink(this.primary, this.tap);

  final StringSink primary;
  final void Function(String line) tap;

  @override
  void write(Object? obj) {
    primary.write(obj);
    tap('$obj');
  }

  @override
  void writeln([Object? obj = '']) {
    primary.writeln(obj);
    tap('$obj');
  }

  @override
  void writeAll(Iterable<Object?> objects, [String separator = '']) {
    primary.writeAll(objects, separator);
    tap(objects.join(separator));
  }

  @override
  void writeCharCode(int charCode) {
    primary.writeCharCode(charCode);
    tap(String.fromCharCode(charCode));
  }
}

/// LAN coordination server for team sessions. Teammates authenticate with
/// a token and can watch live logs, push their modified files into the
/// host project (`lib/` only) and trigger hot reloads on the shared device.
class TeamServer {
  TeamServer({
    required this.projectDir,
    required this.onReload,
    required this.onRestart,
    this.preferredPort = 8511,
  });

  final String projectDir;
  final Future<void> Function() onReload;
  final Future<void> Function() onRestart;

  /// Default port for the shared session. `fluttergo join <ip>` (without
  /// port) assumes 8511, so the host tries it first and falls back to a
  /// free ephemeral port when it is taken (the actual port is always
  /// printed at startup).
  final int preferredPort;

  HttpServer? _server;
  String token = generateToken();
  final _subscribers = <HttpResponse>{};
  var pushesAccepted = 0;

  int get port => _server?.port ?? 0;
  bool get isRunning => _server != null;

  Future<bool> start() async {
    try {
      _server = await HttpServer.bind(InternetAddress.anyIPv4, preferredPort);
    } on SocketException {
      try {
        _server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
      } on SocketException {
        return false;
      }
    }
    unawaited(_serve());
    return true;
  }

  Future<void> stop() async {
    for (final s in Set.of(_subscribers)) {
      try {
        await s.close();
      } catch (_) {}
    }
    _subscribers.clear();
    await _server?.close(force: true);
    _server = null;
  }

  void broadcast(String line) {
    if (_subscribers.isEmpty || line.trim().isEmpty) return;
    for (final response in Set.of(_subscribers)) {
      try {
        // SSE frames must reach the client immediately: dart:io buffers
        // response.write() until the buffer fills unless we flush.
        response.write('data: ${jsonEncode(line)}\n\n');
        unawaited(response.flush().then((_) {},
            onError: (_) => _subscribers.remove(response)));
      } catch (_) {
        _subscribers.remove(response);
      }
    }
  }

  Future<void> _serve() async {
    final server = _server;
    if (server == null) return;
    await for (final request in server) {
      try {
        await _handle(request);
      } catch (_) {
        try {
          await request.response.close();
        } catch (_) {}
      }
    }
  }

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;

    // Token check for everything except the status page (read-only,
    // no secrets).
    if (request.uri.path != '/status' &&
        request.headers.value('x-token') != token &&
        request.uri.queryParameters['token'] != token) {
      response.statusCode = HttpStatus.unauthorized;
      response.write('{"ok":false,"error":"bad token"}');
      await response.close();
      return;
    }

    switch (request.uri.path) {
      case '/status':
        response.headers.contentType = ContentType.json;
        response.write(jsonEncode({
          'ok': true,
          'service': 'fluttergo-team',
          'project': projectDir.split(Platform.pathSeparator).last,
        }));
        await response.close();
      case '/events':
        response.headers.contentType =
            ContentType('text', 'event-stream', charset: 'utf-8');
        response.headers.set('Cache-Control', 'no-cache');
        response.headers.set('Connection', 'keep-alive');
        // Required for SSE: with the default bufferOutput enabled, dart:io
        // never emits the chunks, even after flush().
        response.bufferOutput = false;
        _subscribers.add(response);
        response.write(': connected\n\n');
        await response.flush();
        // Keep the response open; removed when the client disconnects.
        unawaited(response.done.then((_) => _subscribers.remove(response)));
      case '/push':
        final rawPath = request.uri.queryParameters['path'] ?? '';
        final safe = sanitizeLibPath(rawPath);
        if (safe == null) {
          response.statusCode = HttpStatus.badRequest;
          response.write('{"ok":false,"error":"only lib/** files"}');
          await response.close();
          return;
        }
        final body = await utf8.decoder.bind(request).join();
        final file = File('$projectDir${Platform.pathSeparator}$safe');
        await file.parent.create(recursive: true);
        await file.writeAsString(body);
        pushesAccepted++;
        broadcast('[team] file pushed: $rawPath');
        await onReload(); // watcher would catch it anyway; be immediate
        response.write('{"ok":true,"reloaded":true}');
        await response.close();
      case '/reload':
        await onReload();
        response.write('{"ok":true}');
        await response.close();
      case '/restart':
        await onRestart();
        response.write('{"ok":true}');
        await response.close();
      default:
        response.statusCode = HttpStatus.notFound;
        await response.close();
    }
  }
}
