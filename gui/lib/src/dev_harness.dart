/// Écran initial de la coquille (0 = Tableau de bord). Uniquement utilisé
/// pour les captures de validation visuelle
/// (`flutter run --dart-define=FLUTTERGO_SCREEN=3`). 0 en production.
const int kInitialScreen = int.fromEnvironment('FLUTTERGO_SCREEN', defaultValue: 0);
