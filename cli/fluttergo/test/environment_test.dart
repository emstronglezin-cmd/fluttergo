import 'dart:io';

import 'package:fluttergo/src/environment.dart';
import 'package:test/test.dart';

void main() {
  group('checkCommand', () {
    test('succeeds for the current executable (dart --version)', () async {
      // Use the absolute path of the running VM so the test works even
      // when the dart-sdk bin dir is not on PATH.
      final result =
          await checkCommand('Dart', Platform.resolvedExecutable, ['--version']);
      expect(result.ok, isTrue);
      expect(result.optional, isFalse);
      expect(result.detail, isNotEmpty);
    });

    test('fails for a nonexistent executable instead of throwing', () async {
      final result = await checkCommand(
        'Bogus',
        'definitely-not-a-real-binary-xyz',
        ['--version'],
      );
      expect(result.ok, isFalse);
      expect(result.detail, isNotEmpty);
    });

    test('optional flag is carried by CheckResult', () {
      final r = CheckResult('iOS toolchain', false, 'n/a', optional: true);
      expect(r.optional, isTrue);
      expect(CheckResult('Flutter', true, 'ok').optional, isFalse);
    });
  });

  group('findAdb', () {
    // The exact path depends on the machine, but it must never be empty
    // and never throw — it falls back to bare `adb` on PATH.
    test('returns a non-empty candidate without throwing', () {
      expect(findAdb().trim(), isNotEmpty);
    });
  });
}
