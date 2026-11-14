import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../state_scope.dart';
import '../widgets.dart';
import 'wizard_common.dart';

/// Connexion USB — le parcours guidé le plus simple (§5A).
class UsbConnectScreen extends StatefulWidget {
  const UsbConnectScreen({super.key});

  @override
  State<UsbConnectScreen> createState() => _UsbConnectScreenState();
}

class _UsbConnectScreenState extends State<UsbConnectScreen> {
  final _log = ValueNotifier<List<String>>([]);
  bool _busy = false;

  @override
  void dispose() {
    _log.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Connexion USB', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
        const Text('Le parcours recommandé pour débuter : un câble, trois réglages sur le téléphone.', style: TextStyle(color: Color(0xFF7A849E))),
        const SizedBox(height: 16),
        Panel(
          icon: Icons.usb,
          title: 'Étapes sur votre téléphone',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
            WizardStep(n: 1, text: 'Branchez le téléphone au PC avec un câble de DONNÉES (un câble charge-seule ne transmet aucune donnée).'),
            WizardStep(n: 2, text: 'Sur le téléphone : Paramètres → À propos du téléphone → tapez 7 fois « Numéro de build » pour activer les Options développeur.'),
            WizardStep(n: 3, text: 'Activez le « Débogage USB » dans Options développeur.'),
            WizardStep(n: 4, text: 'Déverrouillez l’écran ; lorsqu’on vous le demande, acceptez « Autoriser le débogage USB ? » (cochez « Toujours autoriser » pour ce PC).'),
          ]),
        ),
        const SizedBox(height: 14),
        Panel(
          icon: Icons.search,
          title: 'Détection automatique',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Flutter Go interroge adb (Android Debug Bridge) — il n’invente jamais un appareil. '
                'Le téléphone n’apparaît que lorsqu’adb le confirme.'),
            const SizedBox(height: 10),
            Wrap(spacing: 10, runSpacing: 10, children: [
              FilledButton.icon(
                onPressed: _busy ? null : state.refreshDevices,
                icon: const Icon(Icons.radar),
                label: const Text('Détecter mon téléphone maintenant'),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => runWizardFlow(
                      state: state,
                      args: const ['wifi'],
                      log: _log,
                      setBusy: (b) => setState(() => _busy = b),
                    ),
                icon: const Icon(Icons.swap_horiz),
                label: const Text('Basculer en sans fil ensuite (fluttergo wifi)'),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        if (state.devicesError != null)
          Panel(
            icon: Icons.error_outline,
            title: 'Détection impossible',
            child: Text(state.devicesError!, style: const TextStyle(color: Brand.bad)),
          ),
        const SizedBox(height: 6),
        const Text('Si le téléphone n’apparaît pas : vérifiez la popup USB, essayez un autre câble, puis Redémarrer le serveur adb : '
            '« adb kill-server » puis « adb start-server » dans la console.',
            style: TextStyle(fontSize: 12, color: Color(0xFF7A849E))),
        const SizedBox(height: 12),
        ValueListenableBuilder<List<String>>(
          valueListenable: _log,
          builder: (context, lines, _) => lines.isEmpty
              ? const SizedBox.shrink()
              : LogView(entries: lines.map((l) => LogEntry(LogLevel.info, l)).toList(), maxLines: 80),
        ),
      ]),
    );
  }
}
