import 'dart:io';

import 'package:fluttergo/src/team.dart';
import 'package:test/test.dart';

void main() {
  group('sanitizeLibPath', () {
    test('accepts files under lib/', () {
      expect(sanitizeLibPath('lib/main.dart'), isNotNull);
      final p = sanitizeLibPath('lib/screens/home_screen.dart')!;
      expect(p.contains('screens'), isTrue);
      expect(p.endsWith('home_screen.dart'), isTrue);
    });

    test('normalizes backslashes', () {
      final p = sanitizeLibPath('lib\\models\\user.dart');
      expect(p, isNotNull);
      // Backslashes are normalized to the platform separator (platform-safe:
      // on Windows the separator is '\', on Linux/macOS it is '/').
      final sep = Platform.pathSeparator;
      expect(p, 'lib${sep}models${sep}user.dart');
    });

    test('rejects paths outside lib/', () {
      expect(sanitizeLibPath('android/build.gradle'), isNull);
      expect(sanitizeLibPath('main.dart'), isNull);
    });

    test('rejects traversal attacks', () {
      expect(sanitizeLibPath('lib/../../windows/system32/evil.dll'), isNull);
      expect(sanitizeLibPath('lib/../secret.txt'), isNull);
    });

    test('rejects absolute paths and bare lib', () {
      expect(sanitizeLibPath('/etc/passwd'), isNull);
      expect(sanitizeLibPath('C:/windows/evil'), isNull);
      expect(sanitizeLibPath('lib/'), isNull);
    });
  });

  group('generateToken', () {
    test('produces url-safe tokens of expected length', () {
      final t = generateToken();
      expect(t.length, 16);
      expect(t.contains('='), isFalse);
      expect(t, matches(RegExp(r'^[A-Za-z0-9_-]+$')));
    });

    test('tokens differ across calls', () {
      expect(generateToken(), isNot(generateToken()));
    });
  });

  group('TeeSink', () {
    test('mirrors writes to the primary sink and the tap', () {
      final primary = StringBuffer();
      final tapped = <String>[];
      final tee = TeeSink(primary, tapped.add);
      tee.writeln('hello');
      tee.write('partial');
      tee.writeln();
      expect(primary.toString(), 'hello\npartial\n');
      expect(tapped, ['hello', 'partial', '']);
    });

    test('writeAll joins with the separator for the tap', () {
      final primary = StringBuffer();
      final tapped = <String>[];
      final tee = TeeSink(primary, tapped.add);
      tee.writeAll(['a', 'b', 'c'], ',');
      expect(primary.toString(), 'a,b,c');
      expect(tapped, ['a,b,c']);
    });
  });
}
