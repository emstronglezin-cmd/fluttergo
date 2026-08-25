import 'package:fluttergo/src/commands/attach.dart';
import 'package:test/test.dart';

void main() {
  group('buildAttachArgs', () {
    test('returns bare attach command without a device id', () {
      expect(buildAttachArgs(), ['attach', '--machine']);
    });

    test('ignores empty device ids (auto-discovery)', () {
      expect(buildAttachArgs(deviceId: ''), ['attach', '--machine']);
    });

    test('targets a specific device id when given', () {
      expect(
        buildAttachArgs(deviceId: '00008101-XYZ'),
        ['attach', '--machine', '-d', '00008101-XYZ'],
      );
    });
  });

  group('parseVmServiceUri', () {
    test('extracts an http URI from the standard VM Service banner', () {
      const line = 'A Dart VM Service on iPhone de Lezin is available at: '
          'http://127.0.0.1:52341/abc123=/';
      expect(parseVmServiceUri(line), 'http://127.0.0.1:52341/abc123=/');
    });

    test('extracts a websocket URI', () {
      const line = 'Connecting to ws://192.168.1.20:40987/token=/ws';
      expect(parseVmServiceUri(line), 'ws://192.168.1.20:40987/token=/ws');
    });

    test('returns null for lines without a URI', () {
      expect(parseVmServiceUri('No devices found.'), isNull);
      expect(parseVmServiceUri(''), isNull);
    });
  });
}
