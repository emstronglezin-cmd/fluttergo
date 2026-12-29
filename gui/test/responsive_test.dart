import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluttergo_desktop/main.dart';
import 'package:fluttergo_desktop/src/state.dart';

import 'fake_cli_service.dart';

/// Vérifie qu'aucun écran ne déborde, à trois largeurs de fenêtre réelles
/// (écran large 1500, portable 1240, fenêtre réduite 980).
///
/// Un débordement de mise en page (bandes jaunes et noires) est une erreur
/// silencieuse en production : ce test la transforme en échec.
void main() {
  const screens = [
    'Tableau de bord',
    'Diagnostic',
    'Appareils',
    'Projet Flutter',
    'Connexion USB',
    'Connexion sans fil',
    'Partage APK',
    'Collaboration',
    'Console',
    'Paramètres',
  ];

  for (final size in const [Size(1500, 950), Size(1240, 860), Size(980, 760)]) {
    for (final screen in screens) {
      testWidgets('$screen tient sans débordement en ${size.width.toInt()} px',
          (tester) async {
        final overflows = <String>[];
        final previous = FlutterError.onError;
        FlutterError.onError = (details) {
          if (details.exceptionAsString().contains('overflow')) {
            overflows.add(details.exceptionAsString());
          }
        };
        addTearDown(() => FlutterError.onError = previous);

        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final state = AppState(service: FakeCliService());
        await tester.pumpWidget(FlutterGoApp(state: state));
        await tester.pump();

        if (screen != 'Tableau de bord') {
          await tester.tap(find.descendant(
            of: find.byType(NavigationRail),
            matching: find.text(screen),
          ).first);
          await tester.pumpAndSettle();
        }

        expect(overflows, isEmpty, reason: overflows.join('\n'));
        state.dispose();
      });
    }
  }
}
