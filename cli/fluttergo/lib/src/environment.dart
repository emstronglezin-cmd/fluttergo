import 'dart:io';

/// Result of a single environment check performed by the doctor command.
class CheckResult {
  CheckResult(this.name, this.ok, this.detail, {this.optional = false});

  final String name;
  final bool ok;
  final String detail;

  /// Optional checks never make the overall command fail — they only
  /// produce a warning (e.g. the iOS toolchain outside macOS).
  final bool optional;
}

String joinPath(List<String> parts) => parts.join(Platform.pathSeparator);

Future<CheckResult> checkCommand(
  String name,
  String executable,
  List<String> arguments, {
  String Function(String output)? describe,
}) async {
  try {
    final result = await Process.run(executable, arguments, runInShell: true);
    final output = '${result.stdout}\n${result.stderr}';
    if (result.exitCode == 0) {
      final detail = describe?.call(output) ??
          output.trim().split('\n').first.trim();
      return CheckResult(name, true, detail);
    }
    return CheckResult(name, false, 'exit code ${result.exitCode}: '
        '${output.trim().split('\n').first.trim()}');
  } on ProcessException catch (e) {
    return CheckResult(name, false, e.message);
  }
}

/// Returns an adb executable candidate (path or bare command name).
/// Falls back to `adb` from PATH when no SDK installation is found.
String findAdb() {
  final env = Platform.environment;
  final adbName = Platform.isWindows ? 'adb.exe' : 'adb';
  final sdkCandidates = <String>[
    if (env['FLUTTERGO_ADB'] != null) env['FLUTTERGO_ADB']!,
    if (env['ANDROID_HOME'] != null)
      joinPath([env['ANDROID_HOME']!, 'platform-tools', adbName]),
    if (env['ANDROID_SDK_ROOT'] != null)
      joinPath([env['ANDROID_SDK_ROOT']!, 'platform-tools', adbName]),
    if (Platform.isWindows && env['LOCALAPPDATA'] != null)
      joinPath(
        [env['LOCALAPPDATA']!, 'Android', 'Sdk', 'platform-tools', adbName],
      ),
    if (Platform.isWindows) joinPath(['C:', 'Android', 'sdk', 'platform-tools', 'adb.exe']),
    if (Platform.isMacOS && env['HOME'] != null)
      joinPath([env['HOME']!, 'Library', 'Android', 'sdk', 'platform-tools', adbName]),
    if (Platform.isLinux && env['HOME'] != null)
      joinPath([env['HOME']!, 'Android', 'Sdk', 'platform-tools', adbName]),
  ];
  for (final p in sdkCandidates) {
    if (File(p).existsSync()) return p;
  }
  // Fall back to PATH resolution by the OS shell.
  return 'adb';
}
