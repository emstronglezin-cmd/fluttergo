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
      // preferredPort 0 → bind ephemeral directly
      final started = await server.start();
      expect(started, isTrue);
    });

    tearDown(() async {
      await server.stop();
    });

    Uri uri(String path) =>
        Uri.parse('http://127.0.0.1:${server.port}$path');

    Future<HttpClientResponse> get(String path) async {
      final client = HttpClient();
      final req = await client.getUrl(uri(path));
      final res = await req.close();
      client.close(force: true);
      return res;
    }

    Future<HttpClientResponse> post(String path) async {
      final client = HttpClient();
      final req = await client.postUrl(uri(path));
      final res = await req.close();
      client.close(force: true);
      return res;
    }

    test('starts on a port and reports isRunning', () async {
      expect(server.port, greaterThan(0));
      expect(server.isRunning, isTrue);
    });

    test('/status is readable without token (join handshake)', () async {
      final res = await get('/status');
      expect(res.statusCode, 200);
      final body = jsonDecode(await res.transform(utf8.decoder).join())
          as Map<String, dynamic>;
      expect(body['service'], 'fluttergo-team');
    });

    test('/reload without token is 401 and does not fire', () async {
      final res = await post('/reload');
      expect(res.statusCode, 401);
      expect(reloadCalls, 0);
    });

    test('/reload with the wrong token is 401 and does not fire', () async {
      final res = await post('/reload?token=wrong-token');
      expect(res.statusCode, 401);
      expect(reloadCalls, 0);
    });

    test('/reload with the right token triggers onReload', () async {
      final res = await post('/reload?token=${server.token}');
      expect(res.statusCode, 200);
      expect(reloadCalls, 1);
    });

    test('/restart with an x-token header triggers onRestart', () async {
      final client = HttpClient();
      final req = await client.postUrl(uri('/restart'));
      req.headers.set('x-token', server.token);
      final res = await req.close();
      expect(res.statusCode, 200);
      expect(restartCalls, 1);
      client.close(force: true);
    });

    test('/push rejects paths outside lib/ (400)', () async {
      final res = await post('/push?path=lib/../secret.txt&token=${server.token}');
      expect(res.statusCode, 400);
    });

    test('unknown route returns 404', () async {
      final res = await get('/nope?token=${server.token}');
      expect(res.statusCode, 404);
    });
  });
}
