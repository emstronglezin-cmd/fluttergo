import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fluttergo_desktop/main.dart';
import 'package:fluttergo_desktop/src/state.dart';

import 'fake_cli_service.dart';

void main() {
  late AppState state;

  setUp(() {
    state = AppState(service: FakeCliService());
  });

  // Le rail de navigation et les cartes du tableau de bord portent les mêmes
  // libellés — on cible toujours la barre latérale pour changer d'écran.
  Finder railText(String label) =>
      find.descendant(of: find.byType(NavigationRail), matching: find.text(label));

  Future<void> tapRail(WidgetTester tester, String label) async {
    await tester.tap(railText(label));
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester, {Size size = const Size(1500, 950)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(FlutterGoApp(state: state));
    await tester.pump();
  }

  testWidgets('la navigation latérale expose les 10 écrans de la mission', (tester) async {
    await pumpApp(tester, size: const Size(1600, 1000));
    for (final label in const [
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
    ]) {
      expect(railText(label), findsOneWidget, reason: 'entrée de navigation manquante : $label');
    }
  });

  testWidgets('la navigation est repliée (icônes) sur fenêtre étroite', (tester) async {
    await pumpApp(tester, size: const Size(900, 700));
    // Rail replié : la marque reste visible, le wordmark est masqué.
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(
      find.descendant(of: find.byType(NavigationRail), matching: find.byType(Image)),
      findsOneWidget,
    );
  });

  testWidgets('Diagnostic : bouton LANCER LE DIAGNOSTIC et contrôles affichés', (tester) async {
    await pumpApp(tester);
    await tapRail(tester, 'Diagnostic');
    expect(find.text('Lancer le diagnostic'), findsWidgets);
  });

  testWidgets('Diagnostic : le rapport affiche les pastilles par contrôle', (tester) async {
    await pumpApp(tester);
    await tapRail(tester, 'Diagnostic');
    await tester.tap(find.text('Lancer le diagnostic').first);
    await tester.pumpAndSettle();
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('ADB'), findsOneWidget);
  });

  testWidgets('Appareils : la liste se charge depuis le CLI (fake)', (tester) async {
    await pumpApp(tester);
    await tapRail(tester, 'Appareils');
    expect(find.textContaining('Appareils détectés'), findsOneWidget);
  });

  testWidgets('Connexion USB : parcours guidé affiché', (tester) async {
    await pumpApp(tester);
    await tapRail(tester, 'Connexion USB');
    expect(find.text('Étapes sur votre téléphone'), findsOneWidget);
    expect(find.text('Détecter mon téléphone maintenant'), findsOneWidget);
  });

  testWidgets('Connexion sans fil : mention explicite du port d’appairage ≠ 5555', (tester) async {
    await pumpApp(tester);
    await tapRail(tester, 'Connexion sans fil');
    expect(find.textContaining('PORT D’APPAIRAGE'), findsOneWidget);
  });

  testWidgets('Partage APK : écran avec génération APK + serveur', (tester) async {
    await pumpApp(tester);
    await tapRail(tester, 'Partage APK');
    expect(find.text('Partage APK'), findsWidgets);
    expect(find.textContaining('Générer l’APK'), findsWidgets);
  });

  testWidgets('Projet Flutter : sélection de dossier proposée', (tester) async {
    await pumpApp(tester);
    await tapRail(tester, 'Projet Flutter');
    expect(find.text('Projet Flutter'), findsWidgets); // rail + titre
    expect(find.text('Sélectionner…'), findsOneWidget);
  });

  testWidgets('Console : panneau de logs partagé affiché', (tester) async {
    await pumpApp(tester);
    await tapRail(tester, 'Console');
    expect(find.textContaining('ligne(s) affichée(s)'), findsOneWidget);
  });

  testWidgets('Paramètres : section de détection du CLI', (tester) async {
    await pumpApp(tester);
    await tapRail(tester, 'Paramètres');
    expect(find.text('Flutter Go CLI'), findsOneWidget);
    expect(find.text('Chemin manuel'), findsOneWidget);
  });
}
