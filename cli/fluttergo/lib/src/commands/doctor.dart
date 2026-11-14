import 'dart:convert';
import 'dart:io';

import '../environment.dart';

class DoctorCommand {
  DoctorCommand(this.out, this.err);

  final StringSink out;
  final StringSink err;

  /// [json] prints a machine-readable result (used by the desktop GUI).
  /// Output: {"ok": bool, "failures": int, "warnings": int,
  ///          "checks": [{"name","ok","optional","detail"}, ...]}
  Future<int> run({bool json = false}) async {
    if (!json) {
      out.writeln('Flutter Go 🩺 doctor');
      out.writeln();
    }

    final checks = <Future<CheckResult>>[
      checkCommand(
        'Flutter',
        'flutter',
        ['--version', '--machine'],
        describe: (o) {
          try {
            final start = o.indexOf('{');
            final end = o.lastIndexOf('}');
            final json =
                jsonDecode(o.substring(start, end + 1)) as Map<String, dynamic>;
            return 'Flutter ${json['frameworkVersion']} • '
                'Dart ${json['dartSdkVersion']}';
          } catch (_) {
            return o.trim().split('\n').first;
          }
        },
      ),
      checkCommand('Dart', 'dart', ['--version']),
      _checkAdb(),
      _checkAndroidSdk(),
      checkCommand(
        'Java',
        'java',
        ['-version'],
        describe: (o) =>
            o.trim().split('\n').first.replaceAll('"', '').trim(),
      ),
      checkCommand('Git', 'git', ['--version']),
      _checkIosReadiness(),
    ];

    final results = await Future.wait(checks);
    var failures = 0;
    var warnings = 0;
    for (final r in results) {
      if (!r.ok) {
        if (r.optional) {
          warnings++;
        } else {
          failures++;
        }
      }
    }
    if (json) {
      final payload = {
        'ok': failures == 0,
        'failures': failures,
        'warnings': warnings,
        'checks': results
            .map((r) => {
                  'name': r.name,
                  'ok': r.ok,
                  'optional': r.optional,
                  'detail': r.detail,
                })
            .toList(),
      };
      out.writeln(jsonEncode(payload));
      return failures == 0 ? 0 : 1;
    }
    for (final r in results) {
      final icon = r.ok ? '✓' : (r.optional ? '⚠' : '✗');
      if (!r.ok) {
        if (r.optional) {
          warnings++;
        } else {
          failures++;
        }
      }
      out.writeln('$icon ${r.name.padRight(10)} ${r.detail}');
    }

    out.writeln();
    if (failures == 0) {
      if (warnings == 0) {
        out.writeln('All checks passed.');
      } else {
        out.writeln('All required checks passed '
            '($warnings optional warning(s), nothing to fix for your target).');
      }
      return 0;
    }
    err.writeln('$failures check(s) failed.');
    return 1;
  }

  Future<CheckResult> _checkAdb() async {
    final adb = findAdb();
    final result = await checkCommand('ADB', adb, ['version'], describe: (o) {
      final line = o.trim().split('\n').first;
      return line.replaceFirst('Android Debug Bridge version ', '').trim();
    });
    if (!result.ok) return result;
    // Show connected Android devices. adb can still fail here (daemon
    // restart, permissions) — never crash the whole doctor for it.
    try {
      final devices = await Process.run(adb, ['devices'], runInShell: true);
      final lines = '${devices.stdout}'
          .trim()
          .split('\n')
          .skip(1)
          .where((l) => l.trim().isNotEmpty)
          .toList();
      return CheckResult(
        'ADB',
        true,
        '${result.detail} — ${lines.length} device(s) attached',
      );
    } on ProcessException {
      return CheckResult('ADB', true, '${result.detail} — device count unavailable');
    }
  }

  Future<CheckResult> _checkAndroidSdk() async {
    final env = Platform.environment;
    final sdk = env['ANDROID_HOME'] ??
        env['ANDROID_SDK_ROOT'] ??
        joinPath(['C:', 'Android', 'sdk']);
    if (!Directory(sdk).existsSync()) {
      return CheckResult(
          'Android SDK', false, 'not found (set ANDROID_HOME)');
    }
    final platformsDir = Directory(joinPath([sdk, 'platforms']));
    final buildToolsDir = Directory(joinPath([sdk, 'build-tools']));
    // The SDK root can exist without these (partial install) — report,
    // don't crash.
    final platforms =
        platformsDir.existsSync() ? platformsDir.listSync().length : 0;
    final buildTools =
        buildToolsDir.existsSync() ? buildToolsDir.listSync().length : 0;
    final licenses = File(joinPath([sdk, 'licenses', 'android-sdk-license']))
        .existsSync();
    return CheckResult(
      'Android SDK',
      licenses && platforms > 0,
      '$sdk — $platforms platform(s), $buildTools build-tools, '
      'licenses ${licenses ? 'accepted' : 'NOT accepted'}',
    );
  }

  Future<CheckResult> _checkIosReadiness() async {
    if (!Platform.isMacOS) {
      final os = Platform.operatingSystem;
      return CheckResult(
        'iOS toolchain',
        false,
        'optional — iPhone build/sign requires macOS + Xcode (not available '
        'on $os). Device detection still works: `fluttergo devices`.',
        optional: true,
      );
    }
    return checkCommand('iOS toolchain', 'xcodebuild', ['-version'],
        describe: (o) => o.trim().split('\n').first);
  }
}
