// Générateur des captures de documentation.
//
// Ce n'est pas un test métier, et le fichier ne porte volontairement pas le
// suffixe `_test.dart` : `flutter test` ne le ramasse donc pas. Un rendu
// d'image dépend de la plateforme (polices, antialiasing), ce qui en ferait un
// test instable en intégration continue ; l'exécuter là-bas n'apporterait rien.
//
// Pour régénérer les captures de docs/screenshots/ après une modification de
// l'interface :
//
//   cd gui
//   flutter test test/screenshots_generator.dart --update-goldens
//
// Les images publiées sont ainsi exactement le rendu du code.
//
// Les données affichées viennent de la fixture de test (FakeCliService) : ce
// sont des données d'exemple, jamais une prétention de mesure réelle.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluttergo_desktop/main.dart';
import 'package:fluttergo_desktop/src/cli/cli_service.dart';
import 'package:fluttergo_desktop/src/state.dart';

import 'fake_cli_service.dart';

const _report = '''
{"ok":true,"failures":0,"warnings":1,"checks":[
 {"name":"Flutter","ok":true,"optional":false,"detail":"Flutter 3.27.4 • Dart 3.6.2 • channel stable"},
 {"name":"Dart","ok":true,"optional":false,"detail":"Dart SDK version: 3.6.2 (stable)"},
 {"name":"ADB","ok":true,"optional":false,"detail":"Android Debug Bridge 1.0.41 — 2 appareil(s)"},
 {"name":"Android SDK","ok":true,"optional":false,"detail":"C:\\\\Android\\\\sdk — 2 plateformes installées"},
 {"name":"Java","ok":true,"optional":false,"detail":"openjdk 17.0.12 2024-07-16"},
 {"name":"Git","ok":true,"optional":false,"detail":"git version 2.47.3"},
 {"name":"iOS toolchain","ok":false,"optional":true,"detail":"Non disponible sous Windows — la compilation iOS exige macOS (contrainte Apple)"}
]}''';

const _devices = '''
{"devices":[
 {"name":"Pixel 8 Pro","id":"3A181FDH200XYZ","platform":"android-arm64","emulator":false,"state":"device","source":"adb"},
 {"name":"SM-A546B","id":"192.168.1.42:5555","platform":"android-arm64","emulator":false,"state":"device","source":"adb"},
 {"name":"Pixel 6a","id":"4B091FDH200ABC","platform":"android-arm64","emulator":false,"state":"unauthorized","source":"adb"},
 {"name":"Android SDK emulator","id":"emulator-5554","platform":"android-x64","emulator":true,"state":"device","source":"flutter"},
 {"name":"Chrome","id":"chrome","platform":"web-javascript","emulator":false,"state":"device","source":"flutter"}
]}''';

const _screens = [
  ('01-tableau-de-bord', 'Tableau de bord'),
  ('02-diagnostic', 'Diagnostic'),
  ('03-appareils', 'Appareils'),
  ('04-projet-flutter', 'Projet Flutter'),
  ('05-connexion-usb', 'Connexion USB'),
  ('06-connexion-sans-fil', 'Connexion sans fil'),
  ('07-partage-apk', 'Partage APK'),
  ('08-collaboration', 'Collaboration'),
  ('09-console', 'Console'),
  ('10-parametres', 'Paramètres'),
];

/// Charge les polices réelles du SDK : sans cela, le moteur de test dessine
/// des rectangles à la place du texte.
Future<void> _loadFonts() async {
  final cache = Platform.environment['FLUTTER_ROOT'] != null
      ? '${Platform.environment['FLUTTER_ROOT']}/bin/cache'
      : '${Platform.environment['HOME']}/.local/sdks/flutter/bin/cache';
  // Toutes les graisses utilisées par l'interface : sans elles, le moteur de
  // rendu substitue une police « blocs » et la capture est illisible.
  final fonts = <String, List<String>>{
    'Segoe UI': [
      '$cache/artifacts/material_fonts/Roboto-Light.ttf',
      '$cache/artifacts/material_fonts/Roboto-Regular.ttf',
      '$cache/artifacts/material_fonts/Roboto-Medium.ttf',
      '$cache/artifacts/material_fonts/Roboto-Bold.ttf',
      '$cache/artifacts/material_fonts/Roboto-Black.ttf',
      '$cache/artifacts/material_fonts/Roboto-Italic.ttf',
    ],
    'Consolas': ['/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf'],
    'MaterialIcons': ['$cache/artifacts/material_fonts/MaterialIcons-Regular.otf'],
  };
  for (final entry in fonts.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final file = File(path);
      if (!file.existsSync()) {
        // ignore: avoid_print
        print('police absente : $path');
        continue;
      }
      loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  for (final (file, screen) in _screens) {
    testWidgets('capture $screen', (tester) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final state = AppState(
        service: FakeCliService(reportJson: _report, devicesJson: _devices),
      );
      addTearDown(state.dispose);

      await tester.pumpWidget(FlutterGoApp(state: state));
      await tester.pump();

      await state.probeCli();
      await state.runDoctor();
      await state.refreshDevices();
      if (screen == 'Projet Flutter') {
        state.runController.selectProject(r'C:\dev\mon_app_flutter', 'mon_app_flutter', true, null);
      }
      if (screen == 'Console') {
        state.log(LogLevel.command, r'fluttergo doctor --json');
        state.log(LogLevel.success, 'Diagnostic : 0 échec(s), 1 avertissement(s)');
        state.log(LogLevel.info, 'Appareils détectés : 5');
        state.log(LogLevel.command, 'fluttergo run --all  (C:\\dev\\mon_app_flutter)');
        state.log(LogLevel.success, 'Hot Reload ✓ Pixel 8 Pro');
      }
      await tester.pumpAndSettle();

      if (screen != 'Tableau de bord') {
        await tester.tap(find
            .descendant(of: find.byType(NavigationRail), matching: find.text(screen))
            .first);
        await tester.pumpAndSettle();
      }

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../../../docs/screenshots/$file.png'),
      );
    });
  }
}
