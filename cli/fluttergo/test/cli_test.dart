import 'package:fluttergo/src/cli.dart';
import 'package:fluttergo/src/version.dart';
import 'package:test/test.dart';

void main() {
  group('FlutterGoCli', () {
    test('--version prints the version and exits 0', () async {
      final out = StringBuffer();
      final err = StringBuffer();
      final code = await FlutterGoCli(out, err, null).run(['--version']);
      expect(code, 0);
      expect(out.toString(), contains(flutterGoVersion));
      expect(err.toString(), isEmpty);
    });

    test('help prints usage and exits 0', () async {
      final out = StringBuffer();
      final code = await FlutterGoCli(out, StringBuffer(), null).run(['help']);
      expect(code, 0);
      final usage = out.toString();
      expect(usage, contains('Usage: fluttergo'));
      expect(usage, contains('doctor'));
      expect(usage, contains('devices'));
      expect(usage, contains('share'));
      expect(usage, contains('attach'));
      expect(usage, contains('host'));
      expect(usage, contains('join'));
    });

    test('no arguments prints usage and exits 0', () async {
      final out = StringBuffer();
      final code = await FlutterGoCli(out, StringBuffer(), null).run([]);
      expect(code, 0);
      expect(out.toString(), contains('Usage: fluttergo'));
    });

    test('unknown command exits 64 and reports the command', () async {
      final out = StringBuffer();
      final err = StringBuffer();
      final code =
          await FlutterGoCli(out, err, null).run(['frobnicate']);
      expect(code, 64);
      expect(err.toString(), contains('Unknown command: frobnicate'));
    });
  });
}
