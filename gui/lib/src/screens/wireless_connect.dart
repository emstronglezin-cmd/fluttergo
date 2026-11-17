import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../state_scope.dart';
import '../widgets.dart';
import 'wizard_common.dart';

/// Connexion sans fil (§5B/§5C) : Android 11+ (code d’appairage) ou TCP/IP
/// après un premier `fluttergo wifi` via USB.
class WirelessConnectScreen extends StatefulWidget {
  const WirelessConnectScreen({super.key});

  @override
  State<WirelessConnectScreen> createState() => _WirelessConnectScreenState();
}

class _WirelessConnectScreenState extends State<WirelessConnectScreen> {
  final _ip = TextEditingController();
  final _pairPort = TextEditingController();
  final _connectPort = TextEditingController(text: '5555');
  final _code = TextEditingController();
  final _log = ValueNotifier<List<String>>([]);
  bool _busy = false;

  @override
  void dispose() {
    _ip.dispose();
    _pairPort.dispose();
    _connectPort.dispose();
    _code.dispose();
    _log.dispose();
    super.dispose();
  }

  bool get _endpointValid => RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(_ip.text.trim());

  void _pair() {
    if (!_endpointValid || _pairPort.text.trim().isEmpty || _code.text.trim().length < 6) {
      _log.value = [..._log.value, '✗ Renseignez IP, port d’appairage et le code à 6 chiffres.'];
      return;
    }
    runWizardFlow(
      state: AppStateScope.of(context),
      args: ['wifi', 'pair', '${_ip.text.trim()}:${_pairPort.text.trim()}'],
      stdinLine: _code.text.trim(),
      log: _log,
      setBusy: (b) => setState(() => _busy = b),
    );
  }

  void _connect() {
    if (!_endpointValid || _connectPort.text.trim().isEmpty) {
      _log.value = [..._log.value, '✗ Renseignez IP et port de connexion (5555 par défaut).'];
      return;
    }
    runWizardFlow(
      state: AppStateScope.of(context),
      args: ['wifi', 'connect', '${_ip.text.trim()}:${_connectPort.text.trim()}'],
      log: _log,
      setBusy: (b) => setState(() => _busy = b),
    );
  }

  void _disconnect() {
    runWizardFlow(
      state: AppStateScope.of(context),
      args: const ['wifi', 'disconnect'],
      log: _log,
      setBusy: (b) => setState(() => _busy = b),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Connexion sans fil', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
        const Text('Développer sans câble, via le réseau local. Même réseau Wi-Fi obligatoire.', style: TextStyle(color: Color(0xFF7A849E))),
        const SizedBox(height: 16),
        Panel(
          icon: Icons.looks_one,
          title: 'Méthode A — Android 11+ « Débogage sans fil » (code d’appairage)',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
            WizardStep(n: 1, text: 'PC et téléphone sur le MÊME réseau Wi-Fi (attention : un hotspot peut isoler les clients entre eux).'),
            WizardStep(n: 2, text: 'Téléphone : Options développeur → Débogage sans fil → « Associer l’appareil avec un code d’appairage ».'),
            WizardStep(n: 3, text: 'Sur l’écran d’appairage, relevez l’IP et le PORT D’APPAIRAGE affichés à côté du code — ce port n’est PAS 5555.'),
            WizardStep(n: 4, text: 'Saisissez les valeurs ci-dessous puis « Appairer ». Ensuite, connectez-vous via le port de connexion (5555).'),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          icon: Icons.link,
          title: 'Appairer puis connecter',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
              SizedBox(width: 195, child: TextField(controller: _ip, decoration: const InputDecoration(labelText: 'Adresse IP', hintText: '192.168.1.42'), keyboardType: TextInputType.url)),
              SizedBox(width: 175, child: TextField(controller: _pairPort, decoration: const InputDecoration(labelText: 'Port appairage', hintText: 'ex. 37199'), keyboardType: TextInputType.number)),
              SizedBox(width: 158, child: TextField(controller: _code, decoration: const InputDecoration(labelText: 'Code 6 chiffres', counterText: ''), keyboardType: TextInputType.number, maxLength: 6)),
              FilledButton(onPressed: _busy ? null : _pair, child: const Text('Appairer')),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
              SizedBox(width: 195, child: TextField(controller: _connectPort, decoration: const InputDecoration(labelText: 'Port connexion', hintText: '5555'), keyboardType: TextInputType.number)),
              FilledButton.icon(onPressed: _busy ? null : _connect, icon: const Icon(Icons.wifi), label: const Text('Se connecter')),
              OutlinedButton.icon(onPressed: _busy ? null : _disconnect, icon: const Icon(Icons.link_off), label: const Text('Déconnecter')),
            ]),
            const SizedBox(height: 8),
            const Text('Le port d’appairage change à chaque session ; le port 5555 persiste après un premier « fluttergo wifi » (bascule USB → TCP/IP effectuée par le CLI).',
                style: TextStyle(fontSize: 12, color: Color(0xFF7A849E))),
          ]),
        ),
        const SizedBox(height: 12),
        Panel(
          icon: Icons.usb,
          title: 'Méthode B — TCP/IP via USB (tous Android)',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
            Text('Branchez une première fois en USB, puis utilisez « Basculer en sans fil » : le CLI passe l’appareil en TCP/IP sur 5555 et le reconnecte sans fil.'),
            SizedBox(height: 6),
            Text('Déjà appairé ? « Se connecter » avec IP:5555 suffit — pas besoin de re-scanner le code.', style: TextStyle(fontSize: 12, color: Color(0xFF7A849E))),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          FilledButton.icon(
            onPressed: _busy ? null : state.refreshDevices,
            icon: const Icon(Icons.refresh),
            label: const Text('Actualiser les appareils'),
          ),
          const SizedBox(width: 12),
          Text('${state.devices.length} appareil(s) détecté(s)', style: const TextStyle(fontWeight: FontWeight.w700, color: Brand.navy)),
        ]),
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
