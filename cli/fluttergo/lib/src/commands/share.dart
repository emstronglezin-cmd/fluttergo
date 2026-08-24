import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:qr/qr.dart';

/// Returns the best LAN IPv4 address of this machine, or null.
/// Prefers 192.168.x.x (typical home/office Wi-Fi), then 10.x.x.x.
Future<String?> pickLanIp() async {
  List<InternetAddress> addresses;
  try {
    addresses = (await NetworkInterface.list(
      type: InternetAddressType.IPv4,
      includeLoopback: false,
    ))
        .expand((i) => i.addresses)
        .toList();
  } on SocketException {
    return null;
  }
  String? fallback;
  for (final a in addresses) {
    if (!a.isLoopback && a.type == InternetAddressType.IPv4) {
      if (a.address.startsWith('192.168.')) return a.address;
      if (a.address.startsWith('10.') || fallback == null) fallback = a.address;
    }
  }
  return fallback;
}

bool isPrivateIp(String address) =>
    address.startsWith('192.168.') ||
    address.startsWith('10.') ||
    RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(address);

/// Renders a QR code as terminal-friendly lines using half-block
/// characters (two module rows per text line).
List<String> renderQrAscii(String data, {int quietZone = 4}) {
  final code = QrCode.fromData(
    data: data,
    errorCorrectLevel: QrErrorCorrectLevel.L,
  );
  final image = QrImage(code);
  final n = image.moduleCount;

  // Build padded boolean matrix.
  final size = n + quietZone * 2;
  final dark = List.generate(size, (_) => List.filled(size, false));
  for (var r = 0; r < n; r++) {
    for (var c = 0; c < n; c++) {
      dark[r + quietZone][c + quietZone] = image.isDark(r, c);
    }
  }

  final lines = <String>[];
  for (var row = 0; row < size; row += 2) {
    final buffer = StringBuffer();
    for (var col = 0; col < size; col++) {
      final top = dark[row][col];
      final bottom = row + 1 < size ? dark[row + 1][col] : false;
      if (top && bottom) {
        buffer.write('█');
      } else if (top) {
        buffer.write('▀');
      } else if (bottom) {
        buffer.write('▄');
      } else {
        buffer.write(' ');
      }
    }
    lines.add(buffer.toString());
  }
  return lines;
}

class ShareCommand {
  ShareCommand(this.out, this.err);

  final StringSink out;
  final StringSink err;

  static const apkPathSegments = [
    'build',
    'app',
    'outputs',
    'flutter-apk',
    'app-debug.apk',
  ];

  Future<int> run({bool noBuild = false}) async {
    final projectDir = Directory.current.path;
    final pubspec = File(_join(projectDir, 'pubspec.yaml'));
    if (!pubspec.existsSync()) {
      err.writeln('No pubspec.yaml found. Run inside a Flutter project.');
      return 1;
    }

    final ip = await pickLanIp();
    if (ip == null || !isPrivateIp(ip)) {
      err.writeln('Could not find a LAN IPv4 address for this computer.');
      err.writeln('Connect the PC to the same network as the phone.');
      return 1;
    }

    final apkFile = File(_joinAll([projectDir, ...apkPathSegments]));

    if (noBuild && apkFile.existsSync()) {
      out.writeln('Using existing APK: ${apkFile.path}');
    } else {
      out.writeln('Building debug APK (this can take a while)...');
      out.writeln();
      final buildCode = await _buildApk(projectDir);
      if (buildCode != 0) {
        err.writeln();
        err.writeln('APK build failed (exit $buildCode).');
        return 1;
      }
      if (!apkFile.existsSync()) {
        err.writeln('Build succeeded but APK not found at:');
        err.writeln('  ${apkFile.path}');
        return 1;
      }
    }

    HttpServer? server;
    try {
      server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
    } on SocketException catch (e) {
      err.writeln('Could not start local HTTP server: ${e.message}');
      return 1;
    }
    final port = server.port;
    final url = 'http://$ip:$port/app.apk';

    unawaited(_serve(server, apkFile));

    out.writeln();
    out.writeln('════════════════════════════════════════════════');
    for (final line in renderQrAscii(url)) {
      out.writeln('  $line');
    }
    out.writeln('════════════════════════════════════════════════');
    out.writeln();
    out.writeln('📲 Scan this QR code with your phone');
    out.writeln('   (same Wi-Fi network as this PC), then open the URL.');
    out.writeln('   Download the APK and install it (allow "unknown sources").');
    out.writeln();
    out.writeln('URL: $url');
    out.writeln('APK: ${apkFile.lengthSync()} bytes');
    out.writeln();
    out.writeln('Note: if the phone cannot connect, allow Node.js/Dart '
        'through the Windows Firewall for private networks.');
    out.writeln('Press [q] to stop sharing.');

    final done = Completer<void>();
    try {
      stdin.echoMode = false;
      stdin.lineMode = false;
    } on StdinException {
      // Non-interactive stdin.
    }
    late final StreamSubscription<List<int>> sub;
    sub = stdin.listen((data) {
      for (final byte in data) {
        if (byte == 113 || byte == 81) { // q / Q
          done.complete();
          return;
        }
      }
    }, onDone: done.complete);

    await done.future;
    await sub.cancel();
    await server.close(force: true);
    out.writeln();
    out.writeln('Sharing stopped.');
    return 0;
  }

  Future<int> _buildApk(String projectDir) async {
    Process? process;
    try {
      process = await Process.start(
        'flutter',
        ['build', 'apk', '--debug'],
        workingDirectory: projectDir,
        runInShell: true,
      );
    } on ProcessException catch (e) {
      err.writeln('Failed to start flutter build: ${e.message}');
      return 1;
    }
    process.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) => out.writeln('  $line'));
    process.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen((line) => out.writeln('  $line'));
    return process.exitCode;
  }

  Future<void> _serve(HttpServer server, File apkFile) async {
    await for (final request in server) {
      final path = request.uri.path;
      try {
        if (path == '/app.apk' || path.startsWith('/app.apk')) {
          final bytes = apkFile.readAsBytesSync();
          request.response.headers.contentType = ContentType.binary;
          request.response.headers.set(
            'Content-Disposition',
            'attachment; filename="app-debug.apk"',
          );
          request.response.add(bytes);
          await request.response.close();
        } else {
          request.response.headers.contentType = ContentType.html;
          request.response.write('<!DOCTYPE html><html><body>'
              '<p><a href="/app.apk">Download APK</a></p>'
              '</body></html>');
          await request.response.close();
        }
      } catch (_) {
        try {
          await request.response.close();
        } catch (_) {}
      }
    }
  }
}

String _join(String a, String b) => '$a${Platform.pathSeparator}$b';

String _joinAll(List<String> parts) => parts.join(Platform.pathSeparator);
