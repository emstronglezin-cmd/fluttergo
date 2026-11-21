/// Conseils associés à chaque contrôle de `fluttergo doctor`.
///
/// Le diagnostic brut répond « ce contrôle a échoué ». Une personne qui
/// découvre Flutter a besoin de trois choses de plus : ce que cela signifie,
/// ce que cela empêche, et quoi faire exactement. Ce fichier porte ces textes
/// et rien d'autre : aucune vérification n'est inventée ici, les résultats
/// viennent tous du CLI.
library;

/// Une action de correction proposée à l'utilisateur.
class DoctorFix {
  const DoctorFix({
    required this.label,
    required this.detail,
    this.command,
    this.automatic = false,
    this.requiresAdmin = false,
  });

  /// Libellé du bouton.
  final String label;

  /// Ce que fait l'action, en une phrase.
  final String detail;

  /// Commande shell à exécuter (affichée, copiable, ou lancée par la GUI).
  final String? command;

  /// `true` uniquement pour les actions que Flutter Go exécute lui-même et
  /// dont l'effet est sûr et réversible (ex. redémarrer le serveur adb).
  final bool automatic;

  /// `true` pour les actions à effectuer dans une fenêtre administrateur.
  final bool requiresAdmin;
}

/// Explication d'un contrôle : conséquence + remèdes, dans l'ordre conseillé.
class DoctorHelp {
  const DoctorHelp({
    required this.impact,
    this.fixes = const [],
  });

  /// Ce que l'absence de cet outil empêche concrètement.
  final String impact;

  /// Actions proposées, de la plus simple à la plus lourde.
  final List<DoctorFix> fixes;
}

const _flutterFixes = [
  DoctorFix(
    label: 'Installer le SDK Flutter',
    detail: 'Téléchargez le SDK officiel puis ajoutez « flutter\\bin » au PATH.',
    command: 'https://docs.flutter.dev/get-started/install/windows',
  ),
  DoctorFix(
    label: 'Vérifier le PATH',
    detail: 'Ouvrez un NOUVEAU terminal après modification du PATH, puis relancez '
        'la détection.',
    command: 'flutter --version',
  ),
];

const _androidSdkFixes = [
  DoctorFix(
    label: 'Installer Android Studio',
    detail: 'Le SDK Android est fourni par Android Studio (ou les command-line '
        'tools). Au premier lancement, Android Studio propose de l’installer.',
    command: 'https://developer.android.com/studio',
  ),
  DoctorFix(
    label: 'Déclarer le SDK',
    detail: 'Indiquez son chemin au SDK Flutter (une seule fois).',
    command: 'flutter config --android-sdk <chemin-du-sdk>',
  ),
];

const _adbFixes = [
  DoctorFix(
    label: 'Redémarrer le serveur adb',
    detail: 'Action sûre : coupe et relance le démon adb local. Les appareils '
        'réapparaissent en quelques secondes.',
    command: 'adb kill-server && adb start-server',
    automatic: true,
  ),
  DoctorFix(
    label: 'Installer les Platform-Tools',
    detail: 'adb est fourni avec les Platform-Tools du SDK Android. Ils se '
        'trouvent dans %ANDROID_HOME%\\platform-tools.',
    command: 'https://developer.android.com/tools/releases/platform-tools',
  ),
  DoctorFix(
    label: 'Déclarer un adb précis',
    detail: 'Si plusieurs versions d’adb coexistent, indiquez celle à utiliser '
        'dans la variable d’environnement FLUTTERGO_ADB (puis relancez l’app).',
    command: 'setx FLUTTERGO_ADB "C:\\Android\\platform-tools\\adb.exe"',
  ),
];

const _javaFixes = [
  DoctorFix(
    label: 'Installer un JDK 17',
    detail: 'Les builds Android récents exigent un JDK 17. Android Studio en '
        'embarque un : « Embedded JDK » dans Settings → Build Tools.',
    command: 'https://adoptium.net/',
  ),
  DoctorFix(
    label: 'Déclarer JAVA_HOME',
    detail: 'Pointez JAVA_HOME vers le dossier du JDK, puis relancez la détection.',
    command: 'setx JAVA_HOME "C:\\Program Files\\Eclipse Adoptium\\jdk-17"',
  ),
];

const _gitFixes = [
  DoctorFix(
    label: 'Installer Git',
    detail: 'Git reste facultatif pour lancer une app, mais Flutter en a besoin '
        'pour récupérer certains packages et pour la gestion de version.',
    command: 'https://git-scm.com/download/win',
  ),
];

const _dartFixes = [
  DoctorFix(
    label: 'Utiliser le Dart du SDK Flutter',
    detail: 'Le SDK Flutter embarque son propre Dart : installez Flutter plutôt '
        'qu’un SDK Dart séparé, pour éviter deux versions concurrentes.',
    command: 'flutter doctor -v',
  ),
];

/// Conseils par nom de contrôle, tel que le CLI le publie.
const Map<String, DoctorHelp> doctorGuidance = {
  'Flutter': DoctorHelp(
    impact: 'Sans le SDK Flutter, aucun projet ne peut être compilé ni lancé : '
        'les boutons « Démarrer » et « Partage APK » resteront inutilisables.',
    fixes: _flutterFixes,
  ),
  'Dart': DoctorHelp(
    impact: 'Dart est le langage de Flutter. Une version absente ou trop ancienne '
        'bloque la récupération des dépendances du projet.',
    fixes: _dartFixes,
  ),
  'ADB': DoctorHelp(
    impact: 'Sans adb, Flutter Go ne peut ni détecter un téléphone branché en USB, '
        'ni établir une connexion sans fil.',
    fixes: _adbFixes,
  ),
  'Android SDK': DoctorHelp(
    impact: 'Sans SDK Android, l’application se lance sur le Web mais aucun APK ne '
        'peut être compilé : le partage par QR code reste indisponible.',
    fixes: _androidSdkFixes,
  ),
  'Java': DoctorHelp(
    impact: 'Le compilateur Android (Gradle) s’exécute sur la JVM : sans JDK, la '
        'compilation s’arrête dès le début.',
    fixes: _javaFixes,
  ),
  'Git': DoctorHelp(
    impact: 'Facultatif pour l’exécution courante. Nécessaire pour récupérer '
        'certains packages et pour versionner le projet.',
    fixes: _gitFixes,
  ),
  'iOS toolchain': DoctorHelp(
    impact: 'Contrôle volontairement optionnel hors macOS : compiler ou signer une '
        'app iOS exige macOS et Xcode. Depuis Windows, seule la connexion à une app '
        'déjà installée (Attach) est possible.',
  ),
};

/// Conseils pour un contrôle inconnu du catalogue (nouvelle version du CLI).
DoctorHelp fallbackGuidance(String name) => const DoctorHelp(
      impact: 'Ce contrôle conditionne une partie des fonctionnalités de Flutter Go.',
      fixes: [
        DoctorFix(
          label: 'Diagnostic détaillé',
          detail: 'Le CLI décrit la cause précise de cet échec.',
          command: 'fluttergo doctor',
        ),
      ],
    );

DoctorHelp guidanceFor(String name) => doctorGuidance[name] ?? fallbackGuidance(name);
