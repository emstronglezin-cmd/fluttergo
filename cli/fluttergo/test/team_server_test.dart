import 'dart:convert';
import 'dart:io';

import 'package:fluttergo/src/team.dart';
import 'package:test/test.dart';

void main() {
  group('TeamServer (HTTP integration)', () {
    late TeamServer server;
    var reloadCalls = 0;
    var restartCalls = 0;

    setUp(() async {
      reloadCalls = 0;
      restartCalls = 0;
      server = TeamServer(
        projectDir: Directory.current.path,
        onReload: () async => reloadCalls++,
        onRestart: () async => restartCalls++,
        preferredPort: 0, // always a free ephemeral port in tests
      );
      final started = await server.start();
      expect(started, isTrue);
    });

    tearDown(() async {
      await server.stop();
    });

    Uri uri(String path) =>
        Uri.parse('http://127.0.0.1:${server.port}$path');

    /// Performs one request and returns (statusCode, body).
    /// The client is kept open until the body is fully read.
    Future<(int, String)> request(
      String method,
      String path, {
      Map<String, String>? headers,
    }) async {
      final client = HttpClient();
      try {
        final req = await client.openUrl(method, uri(path));
        headers?.forEach(req.headers.set);
        final res = await req.close();
        final body = await res.transform(utf8.decoder).join();
        return (res.statusCode, body);
      } finally {
        client.close(force: true);
      }
    }

    test('starts on a port and reports isRunning', () async {
      expect(server.port, greaterThan(0));
      expect(server.isRunning, isTrue);
    });

    test('/status is readable without token (join handshake)', () async {
      final (status, body) = await request('GET', '/status');
      expect(status, 200);
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      expect(decoded['service'], 'fluttergo-team');
    });

    test('/reload without token is 401 and does not fire', () async {
      final (status, _) = await request('POST', '/reload');
      expect(status, 401);
      expect(reloadCalls, 0);
    });

    test('/reload with the wrong token is 401 and does not fire', () async {
      final (status, _) = await request('POST', '/reload?token=wrong-token');
      expect(status, 401);
      expect(reloadCalls, 0);
    });

    test('/reload with the right token triggers onReload', () async {
      final (status, _) = await request('POST', '/reload?token=${server.token}');
      expect(status, 200);
      expect(reloadCalls, 1);
    });

    test('/restart with an x-token header triggers onRestart', () async {
      final (status, _) = await request(
        'POST',
        '/restart',
        headers: {'x-token': server.token},
      );
      expect(status, 200);
      expect(restartCalls, 1);
    });

    test('/push rejects paths outside lib/ (400)', () async {
      final (status, _) = await request(
        'POST',
        '/push?path=lib/../secret.txt&token=${server.token}',
      );
      expect(status, 400);
    });

    test('unknown route returns 404', () async {
      final (status, _) = await request('GET', '/nope?token=${server.token}');
      expect(status, 404);
    });
  });
}
