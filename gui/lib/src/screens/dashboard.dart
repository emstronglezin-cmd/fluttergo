import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_models.dart';
import '../state_scope.dart';
import '../widgets.dart';

/// Tableau de bord : la réponse à « où j'en suis ? » et « que faire ensuite ? ».
///
/// Trois blocs, dans l'ordre où un développeur les consulte : l'état de
/// l'environnement, les appareils réellement prêts, le projet en cours. Les
/// valeurs affichées proviennent du diagnostic CLI et d'adb ; tant qu'elles
/// n'ont pas été mesurées, l'écran le dit au lieu d'afficher un zéro trompeur.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenScreen});

  final void Function(int index) onOpenScreen;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final report = state.doctor;
    final okChecks = report?.checks.where((c) => c.ok).length ?? 0;
    final ready = state.usableDevices.toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ScreenHeader(
          title: 'Tableau de bord',
          subtitle: 'Votre environnement Flutter Go, mesuré en direct.',
          actions: [
            OutlinedButton.icon(
              onPressed: state.doctorRunning ? null : () => state.runDoctor(),
              icon: state.doctorRunning ? const InlineSpinner(size: 14, color: Brand.navy) : const Icon(Icons.play_arrow),
              label: Text(state.doctorRunning ? 'Analyse…' : 'Lancer le diagnostic'),
            ),
            FilledButton.icon(
              onPressed: () => onOpenScreen(3),
              icon: const Icon(Icons.folder_open),
              label: const Text('Ouvrir un projet'),
            ),
          ],
        ),

        // --- Bandeau de synthèse ---
        _SummaryBanner(
          report: report,
          cliReady: state.cliReady,
          readyDevices: ready.length,
          projectName: state.runController.projectName,
          projectValid: state.runController.projectValid,
          onOpenScreen: onOpenScreen,
        ),
        const SizedBox(height: 16),

        // --- Indicateurs ---
        Row(children: [
          _Kpi(
            title: 'Diagnostic',
            value: report == null ? '—' : '$okChecks/${report.checks.length}',
            hint: report == null
                ? 'pas encore lancé'
                : (report.ok ? 'tous les contrôles passent' : '${report.failures} à corriger'),
            icon: Icons.monitor_heart,
            tone: report == null ? Brand.inkFaint : (report.ok ? Brand.ok : Brand.bad),
            onTap: () => onOpenScreen(1),
          ),
          const SizedBox(width: 14),
          _Kpi(
            title: 'Appareils prêts',
            value: '${ready.length}',
            hint: ready.isEmpty
                ? 'aucun appareil confirmé'
                : ready.map((d) => d.transportLabel).toSet().join(' · '),
            icon: Icons.devices_other,
            tone: ready.isEmpty ? Brand.inkFaint : Brand.ok,
            onTap: () => onOpenScreen(2),
          ),
          const SizedBox(width: 14),
          _Kpi(
            title: 'CLI',
            value: state.cliReady == true ? 'OK' : (state.cliReady == null ? '…' : 'absent'),
            hint: state.cliReady == true ? state.cliVersion.replaceFirst('Flutter Go CLI ', 'v') : 'non détecté',
            icon: Icons.terminal,
            tone: state.cliReady == true ? Brand.ok : (state.cliReady == null ? Brand.amber : Brand.bad),
            onTap: () => onOpenScreen(9),
          ),
        ]),
        const SizedBox(height: 16),

        // --- Contenu principal ---
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 3,
            child: Column(children: [
              Panel(
                icon: Icons.rocket_launch,
                title: 'Prochaines étapes',
                subtitle: 'Dans l’ordre ; chaque étape s’appuie sur la précédente.',
                child: Column(children: [
                  _NextStep(
                    index: 1,
                    title: 'Vérifier l’environnement',
                    detail: report == null
                        ? 'Flutter Go n’a pas encore mesuré votre poste.'
                        : (report.ok ? 'Environnement opérationnel.' : '${report.failures} point(s) bloquant(s) détecté(s).'),
                    done: report?.ok == true,
                    onTap: () => onOpenScreen(1),
                  ),
                  _NextStep(
                    index: 2,
                    title: 'Connecter un téléphone',
                    detail: ready.isEmpty
                        ? 'Par câble USB (2 minutes) ou sans fil sur Android 11 et plus.'
                        : '${ready.length} appareil(s) confirmé(s) par adb.',
                    done: ready.isNotEmpty,
                    onTap: () => onOpenScreen(2),
                  ),
                  _NextStep(
                    index: 3,
                    title: 'Ouvrir un projet et lancer',
                    detail: state.runController.projectPath == null
                        ? 'Choisissez un dossier contenant pubspec.yaml, puis démarrez.'
                        : '${state.runController.projectName ?? 'Projet'} sélectionné.',
                    done: state.runController.projectValid,
                    onTap: () => onOpenScreen(3),
                  ),
                  _NextStep(
                    index: 4,
                    title: 'Partager l’application',
                    detail: 'Compiler un APK et l’installer par QR code, sans store.',
                    done: false,
                    onTap: () => onOpenScreen(6),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              Panel(
                icon: Icons.bolt,
                title: 'Raccourcis',
                child: Wrap(spacing: 10, runSpacing: 10, children: [
                  _Shortcut(icon: Icons.usb, label: 'Connexion USB', onTap: () => onOpenScreen(4)),
                  _Shortcut(icon: Icons.wifi, label: 'Connexion sans fil', onTap: () => onOpenScreen(5)),
                  _Shortcut(icon: Icons.qr_code_2, label: 'Partage APK', onTap: () => onOpenScreen(6)),
                  _Shortcut(icon: Icons.groups, label: 'Collaboration', onTap: () => onOpenScreen(7)),
                  _Shortcut(icon: Icons.terminal, label: 'Console', onTap: () => onOpenScreen(8)),
                ]),
              ),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Column(children: [
              Panel(
                icon: Icons.devices_other,
                title: 'Appareils',
                trailing: IconButton(
                  tooltip: 'Actualiser',
                  onPressed: state.devicesLoading ? null : () => state.refreshDevices(),
                  icon: state.devicesLoading
                      ? const InlineSpinner(size: 15, color: Brand.navy)
                      : const Icon(Icons.refresh, size: 18),
                ),
                child: ready.isEmpty
                    ? EmptyState(
                        icon: Icons.phonelink_off,
                        title: 'Aucun appareil confirmé',
                        message: state.devicesError ??
                            'Branchez un téléphone avec le débogage USB activé, puis actualisez.',
                        action: TextButton(
                          onPressed: () => onOpenScreen(4),
                          child: const Text('Guide de connexion'),
                        ),
                      )
                    : Column(children: [
                        for (final device in ready.take(4)) _DeviceLine(device: device),
                        if (ready.length > 4)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text('+ ${ready.length - 4} autre(s)',
                                style: const TextStyle(fontSize: 12, color: Brand.inkSoft)),
                          ),
                      ]),
              ),
              const SizedBox(height: 16),
              Panel(
                icon: Icons.info_outline,
                title: 'Flutter Go Desktop',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const InfoRow(label: 'Version', value: 'v${Brand.appVersion}'),
                  InfoRow(
                    label: 'CLI',
                    value: state.cliReady == true ? state.cliVersion : 'non détecté',
                  ),
                  if (state.cliReady == true)
                    InfoRow(label: 'Détecté via', value: state.cliSource),
                  const SizedBox(height: 8),
                  const Text(
                    'Flutter Go pilote le SDK Flutter officiel : il ne le remplace pas '
                    'et ne modifie pas votre projet.',
                    style: TextStyle(fontSize: 12, color: Brand.inkSoft, height: 1.45),
                  ),
                ]),
              ),
            ]),
          ),
        ]),
      ]),
    );
  }
}

/// Bandeau de synthèse : une phrase, une couleur, une action.
class _SummaryBanner extends StatelessWidget {
  const _SummaryBanner({
    required this.report,
    required this.cliReady,
    required this.readyDevices,
    required this.projectName,
    required this.projectValid,
    required this.onOpenScreen,
  });

  final DoctorReport? report;
  final bool? cliReady;
  final int readyDevices;
  final String? projectName;
  final bool projectValid;
  final void Function(int index) onOpenScreen;

  @override
  Widget build(BuildContext context) {
    final (tone, title, message, actionLabel, action) = _resolve();
    return Callout(
      tone: tone,
      title: title,
      message: message,
      action: TextButton(onPressed: action, child: Text(actionLabel)),
    );
  }

  (CalloutTone, String, String, String, VoidCallback) _resolve() {
    if (cliReady == false) {
      return (
        CalloutTone.error,
        'Flutter Go CLI introuvable',
        'Flutter Go Desktop est une interface : sans le CLI installé sur ce poste, '
            'aucune action ne peut aboutir.',
        'Voir les paramètres',
        () => onOpenScreen(9),
      );
    }
    if (cliReady == null) {
      return (
        CalloutTone.info,
        'Détection en cours',
        'Recherche de l’exécutable fluttergo et mesure de l’environnement…',
        'Voir le diagnostic',
        () => onOpenScreen(1),
      );
    }
    if (report == null) {
      return (
        CalloutTone.info,
        'Environnement non mesuré',
        'Lancez le diagnostic pour connaître précisément ce qui est prêt et ce qui manque.',
        'Lancer le diagnostic',
        () => onOpenScreen(1),
      );
    }
    if (report!.failures > 0) {
      return (
        CalloutTone.error,
        '${report!.failures} point(s) bloquant(s)',
        'Ces contrôles échouent : ils empêchent au moins une fonctionnalité. '
            'Le diagnostic indique la cause et la correction pour chacun.',
        'Corriger',
        () => onOpenScreen(1),
      );
    }
    if (readyDevices == 0) {
      return (
        CalloutTone.warning,
        'Environnement prêt, aucun appareil',
        'Tout est installé. Il ne reste qu’à connecter un téléphone (USB ou sans fil) '
            'ou à lancer sur le navigateur.',
        'Connecter un appareil',
        () => onOpenScreen(2),
      );
    }
    if (!projectValid) {
      return (
        CalloutTone.info,
        'Appareil prêt — choisissez un projet',
        '$readyDevices appareil(s) confirmé(s). Sélectionnez un dossier Flutter pour démarrer.',
        'Ouvrir un projet',
        () => onOpenScreen(3),
      );
    }
    return (
      CalloutTone.success,
      'Tout est prêt',
      '$readyDevices appareil(s) et le projet « ${projectName ?? ''} » sont prêts : '
          'vous pouvez démarrer avec Hot Reload.',
      'Aller au projet',
      () => onOpenScreen(3),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.title,
    required this.value,
    required this.hint,
    required this.icon,
    required this.tone,
    required this.onTap,
  });

  final String title;
  final String value;
  final String hint;
  final IconData icon;
  final Color tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Brand.line),
            ),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: tone, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(fontSize: 11.5, color: Brand.inkSoft)),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w800, color: Brand.navy, height: 1.15)),
                  Text(hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: Brand.inkFaint)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _NextStep extends StatelessWidget {
  const _NextStep({
    required this.index,
    required this.title,
    required this.detail,
    required this.done,
    required this.onTap,
  });

  final int index;
  final String title;
  final String detail;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
        child: Row(children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: done ? Brand.ok : Brand.paper,
              shape: BoxShape.circle,
              border: Border.all(color: done ? Brand.ok : Brand.line),
            ),
            alignment: Alignment.center,
            child: done
                ? const Icon(Icons.check, size: 15, color: Colors.white)
                : Text('$index',
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800, color: Brand.inkSoft)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Brand.navy)),
              Text(detail, style: const TextStyle(fontSize: 12, color: Brand.inkSoft, height: 1.35)),
            ]),
          ),
          const Icon(Icons.chevron_right, size: 18, color: Brand.inkFaint),
        ]),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 17),
      label: Text(label),
    );
  }
}

class _DeviceLine extends StatelessWidget {
  const _DeviceLine({required this.device});

  final DeviceEntry device;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        Icon(
          switch (device.transport) {
            DeviceTransport.usb => Icons.usb,
            DeviceTransport.wireless => Icons.wifi,
            DeviceTransport.emulator => Icons.phonelink,
            DeviceTransport.web => Icons.language,
            DeviceTransport.unknown => Icons.device_unknown,
          },
          size: 17,
          color: Brand.navy,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(device.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ),
        Tag(label: device.transportLabel, color: Brand.ok),
      ]),
    );
  }
}
