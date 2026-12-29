/// Messages d'erreur lisibles.
///
/// Les exceptions brutes d'un `Process.run` (ex. « ProcessException: The system
/// cannot find the file specified ») ne veulent rien dire pour la personne
/// devant l'écran. Cette couche les traduit en une phrase actionnable, en
/// conservant la cause technique en second plan.
library;

import 'dart:async';
import 'dart:io';

/// Traduit une exception en message utilisateur (français, une phrase).
String humanizeError(Object error, {String? context}) {
  final prefix = context == null ? '' : '$context : ';

  if (error is TimeoutException) {
    final message = (error.message ?? '').trim();
    return '$prefix${message.isEmpty ? 'délai dépassé' : message}. '
        'L’opération a été interrompue au bout du temps imparti.';
  }
  if (error is ProcessException) {
    return '${prefix}commande « ${error.executable} » introuvable ou non exécutable. '
        'Installez l’outil concerné, puis relancez.';
  }
  if (error is SocketException) {
    return '$prefix${_socketHint(error)}';
  }
  if (error is FileSystemException) {
    return '$prefix${error.path ?? 'fichier'} inaccessible '
        '(${error.osError?.message ?? 'erreur d’accès au disque'}).';
  }
  if (error is FormatException) {
    return '${prefix}récupération impossible : les données reçues ne sont pas au format attendu.';
  }
  if (error is StateError) {
    return '$prefix${error.message}';
  }

  final text = '$error';
  // Certains messages système remontent sans type d'exception explicite.
  if (text.contains('cannot find the file') || text.contains('No such file or directory')) {
    return '${prefix}exécutable introuvable sur ce poste.';
  }
  if (text.contains('Permission denied') || text.contains('Access is denied')) {
    return '${prefix}accès refusé : vérifiez les droits sur le dossier, ou qu’aucune '
        'autre instance ne verrouille le fichier.';
  }
  return '$prefix$text';
}

String _socketHint(SocketException e) {
  final code = e.osError?.errorCode;
  if (code == 10061 || e.message.contains('Connection refused')) {
    return 'connexion refusée : la session n’est plus active, ou le pare-feu '
        'Windows bloque le port.';
  }
  if (code == 11001 || e.message.contains('Failed host lookup')) {
    return 'adresse introuvable : vérifiez l’IP, et que PC et téléphone sont sur '
        'le même réseau.';
  }
  if (code == 10065 || e.message.contains('No route to host')) {
    return 'hôte injoignable : appareil éteint, ou réseau différent (le point '
        'd’accès du téléphone isole souvent les clients entre eux).';
  }
  return 'réseau indisponible (${e.osError?.message ?? e.message}).';
}
