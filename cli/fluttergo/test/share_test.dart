import 'package:fluttergo/src/commands/share.dart';
import 'package:test/test.dart';

void main() {
  group('renderQrAscii', () {
    test('renders non-empty square-ish output for a URL', () {
      final lines = renderQrAscii('http://192.168.1.10:8080/app.apk');
      expect(lines, isNotEmpty);
      // All lines should share the same width.
      final widths = lines.map((l) => l.length).toSet();
      expect(widths.length, 1);
      // Should contain only QR block characters and spaces.
      final allowed = RegExp(r'^[█▀▄ ]+$');
      for (final line in lines) {
        expect(allowed.hasMatch(line), isTrue);
      }
    });

    test('includes a quiet zone (white border)', () {
      final lines = renderQrAscii('hello', quietZone: 4);
      expect(lines.first.trim(), isEmpty);
      expect(lines.last.trim(), isEmpty);
    });
  });

  group('isPrivateIp', () {
    test('recognizes private ranges', () {
      expect(isPrivateIp('192.168.1.42'), isTrue);
      expect(isPrivateIp('10.0.0.5'), isTrue);
      expect(isPrivateIp('172.16.3.9'), isTrue);
      expect(isPrivateIp('172.31.255.1'), isTrue);
    });

    test('rejects non-private addresses', () {
      expect(isPrivateIp('172.32.0.1'), isFalse);
      expect(isPrivateIp('8.8.8.8'), isFalse);
      expect(isPrivateIp('127.0.0.1'), isFalse);
    });
  });

  group('pickLanIp', () {
    test('returns null or a private IPv4 on this machine', () async {
      final ip = await pickLanIp();
      if (ip != null) {
        expect(ip.contains('.'), isTrue);
        expect(ip.startsWith('127.'), isFalse);
      }
    });
  });
}
