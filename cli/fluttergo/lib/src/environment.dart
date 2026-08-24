import 'dart:io';

/// Result of a single environment check performed by the doctor command.
class CheckResult {
  CheckResult(this.name, this.ok, this.detail);

  final String name;
  final bool ok;
  final String detail;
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

/// Returns an adb executable candidate (path or bare command name),
/// or null if no plausible installation was found.
String? findAdb() {
  final env = Platform.environment;
  final sdkCandidates = <String>[
    if (env['FLUTTERGO_ADB'] != null) env['FLUTTERGO_ADB']!,
    if (env['ANDROID_HOME'] != null)
      joinPath([env['ANDROID_HOME']!, 'platform-tools', 'adb.exe']),
    if (env['ANDROID_SDK_ROOT'] != null)
      joinPath([env['ANDROID_SDK_ROOT']!, 'platform-tools', 'adb.exe']),
    if (env['LOCALAPPDATA'] != null)
      joinPath(
        [env['LOCALAPPDATA']!, 'Android', 'Sdk', 'platform-tools', 'adb.exe'],
      ),
    joinPath(['C:', 'Android', 'sdk', 'platform-tools', 'adb.exe']),
  ];
  for (final p in sdkCandidates) {
    if (File(p).existsSync()) return p;
  }
  // Fall back to PATH resolution by the OS shell.
  return 'adb';
}
