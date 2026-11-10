import 'dart:io';

import 'package:fluttergo/src/commands/join.dart';
import 'package:test/test.dart';

void main() {
  group('LocalLibWatcher', () {
    late Directory tmp;
    late Directory lib;

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('fluttergo_watch_');
      lib = Directory('${tmp.path}${Platform.pathSeparator}lib');
      lib.createSync(recursive: true);
    });

    tearDown(() {
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    });

    File writeLib(String rel, String content) {
      final file = File('${lib.path}${Platform.pathSeparator}$rel');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(content);
      return file;
    }

    test('reports nothing on the first scan after startup (baseline primed)', () {
      writeLib('main.dart', 'void main() {}');
      final watcher = LocalLibWatcher(lib);
      expect(watcher.scanChanges(), isEmpty);
    });

    test('reports a modified lib file relative to the project root', () {
      writeLib('main.dart', 'void main() {}');
      final watcher = LocalLibWatcher(lib);
      final file = writeLib('screens/home_screen.dart', 'class HomeScreen {}');
      // Force a distinct mtime even on filesystems with 1s granularity.
      file.setLastModifiedSync(DateTime.now().add(const Duration(seconds: 3)));
      final changed = watcher.scanChanges();
      expect(changed, ['lib/screens/home_screen.dart']);
    });

    test('ignores unchanged files and reports subsequent edits', () {
      writeLib('main.dart', 'void main() {}');
      final watcher = LocalLibWatcher(lib);
      expect(watcher.scanChanges(), isEmpty);
      final f = File('${lib.path}${Platform.pathSeparator}main.dart');
      f.writeAsStringSync('void main() { print(1); }');
      f.setLastModifiedSync(DateTime.now().add(const Duration(seconds: 3)));
      expect(watcher.scanChanges(), ['lib/main.dart']);
      // No further change -> nothing reported.
      expect(watcher.scanChanges(), isEmpty);
    });

    test('uses forward slashes even on backslash filesystems', () {
      writeLib('models/user_model.dart', 'class UserModel {}');
      final watcher = LocalLibWatcher(lib);
      final f = File('${lib.path}${Platform.pathSeparator}models${Platform.pathSeparator}user_model.dart');
      f.setLastModifiedSync(DateTime.now().add(const Duration(seconds: 3)));
      final changed = watcher.scanChanges();
      expect(changed.single, 'lib/models/user_model.dart');
      expect(changed.single.contains(r'\'), isFalse);
    });
  });
}
