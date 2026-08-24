import 'dart:convert';
import 'dart:io';

import '../environment.dart';

class DoctorCommand {
  DoctorCommand(this.out, this.err);

  final StringSink out;
  final StringSink err;

  Future<int> run() async {
    out.writeln('Flutter Go 🩺 doctor');
    out.writeln();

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
    for (final r in results) {
      final icon = r.ok ? '✓' : '✗';
      if (!r.ok) failures++;
      out.writeln('$icon ${r.name.padRight(10)} ${r.detail}');
    }

    out.writeln();
    if (failures == 0) {
      out.writeln('All checks passed.');
      return 0;
    }
    err.writeln('$failures check(s) failed.');
    return 1;
  }

  Future<CheckResult> _checkAdb() async {
    final adb = findAdb();
    if (adb == null) {
      return CheckResult('ADB', false, 'not found');
    }
    final result = await checkCommand('ADB', adb, ['version'], describe: (o) {
      final line = o.trim().split('\n').first;
      return line.replaceFirst('Android Debug Bridge version ', '').trim();
    });
    if (!result.ok) return result;
    // Show connected Android devices.
    final devices = await Process.run(adb, ['devices']);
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
    final platforms =
        Directory(joinPath([sdk, 'platforms'])).listSync().length;
    final buildTools =
        Directory(joinPath([sdk, 'build-tools'])).listSync().length;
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
      return CheckResult(
        'iOS toolchain',
        false,
        'iPhone build/sign requires macOS + Xcode — not available on Windows. '
        'Device detection still works if iTunes is installed.',
      );
    }
    return checkCommand('iOS toolchain', 'xcodebuild', ['-version'],
        describe: (o) => o.trim().split('\n').first);
  }
}
