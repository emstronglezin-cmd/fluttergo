import 'package:fluttergo/src/commands/wifi.dart';
import 'package:test/test.dart';

void main() {
  group('parseAdbDevices', () {
    test('parses usb and wireless entries', () {
      const input = '''
List of devices attached
R58N1234ABC         device product:pixel model:Pixel_7 device:pixel
192.168.1.42:5555   device
emulator-5554       offline
* daemon started successfully *
''';
      final entries = parseAdbDevices(input);
      expect(entries, hasLength(3));
      expect(entries[0].serial, 'R58N1234ABC');
      expect(entries[0].isWireless, isFalse);
      expect(entries[1].serial, '192.168.1.42:5555');
      expect(entries[1].isWireless, isTrue);
      expect(entries[2].state, 'offline');
    });

    test('returns empty when no devices', () {
      expect(parseAdbDevices('List of devices attached\n'), isEmpty);
    });
  });

  group('parseWlanIp', () {
    test('extracts the wlan0 inet address', () {
      const input = '''
12: wlan0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 ...
    inet 192.168.1.42/24 brd 192.168.1.255 scope global wlan0
''';
      expect(parseWlanIp(input), '192.168.1.42');
    });

    test('returns null without an address', () {
      expect(parseWlanIp('no address here'), isNull);
    });
  });
}
