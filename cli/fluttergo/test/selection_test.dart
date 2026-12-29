import 'package:fluttergo/src/commands/run.dart';
import 'package:test/test.dart';

void main() {
  group('parseDeviceSelection', () {
    test('parses a single index', () {
      expect(parseDeviceSelection('2', 3), [1]);
    });

    test('parses multiple comma-separated indices', () {
      expect(parseDeviceSelection('1,3', 3), [0, 2]);
      expect(parseDeviceSelection(' 1 , 2 ', 3), [0, 1]);
    });

    test('empty input returns null (caller default)', () {
      expect(parseDeviceSelection('', 3), isNull);
      expect(parseDeviceSelection('   ', 3), isNull);
    });

    test('invalid index returns empty list (error)', () {
      expect(parseDeviceSelection('4', 3), isEmpty);
      expect(parseDeviceSelection('0', 3), isEmpty);
      expect(parseDeviceSelection('abc', 3), isEmpty);
      expect(parseDeviceSelection('1,x', 3), isEmpty);
    });
  });
}
