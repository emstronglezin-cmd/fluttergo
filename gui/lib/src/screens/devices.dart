import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_models.dart';
import '../state_scope.dart';
import '../widgets.dart';
import 'attach.dart';

/// Appareils : liste temps réel (adb) + raccourcis vers les deux assistants.
class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key, required this.onOpenUsb, required this.onOpenWireless});

  final VoidCallback onOpenUsb;
  final VoidCallback onOpenWireless;

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  @override
  void initState() {
    super.initState();
    // Détection automatique à l'ouverture (§5 — auto-refresh).
    WidgetsBinding.instance.addPostFrameCallback((_) => AppStateScope.of(context).refreshDevices());
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Appareils', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
              Text('Vos appareils détectés par adb — rien n’est affiché sans confirmation.', style: TextStyle(color: Color(0xFF7A849E))),
            ]),
          ),
          FilledButton.icon(
            onPressed: state.devicesLoading ? null : state.refreshDevices,
            icon: state.devicesLoading
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.refresh),
            label: Text(state.devicesLoading ? 'Actualisation…' : 'Actualiser les appareils'),
          ),
        ]),
        const SizedBox(height: 14),
        _DeviceTable(devices: state.devices, error: state.devicesError, loading: state.devicesLoading),
        const SizedBox(height: 16),
        const Text('Connecter un appareil', style: TextStyle(fontWeight: FontWeight.w800, color: Brand.navy)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _ActionCard(icon: Icons.usb, title: 'Connexion USB', hint: 'Câble + mode développeur — 2 minutes', onTap: widget.onOpenUsb)),
          const SizedBox(width: 12),
          Expanded(child: _ActionCard(icon: Icons.wifi, title: 'Connexion sans fil', hint: 'Android 11+ avec code, ou TCP/IP 5555', onTap: widget.onOpenWireless)),
        ]),
        const SizedBox(height: 12),
        _ActionCard(
          icon: Icons.phone_iphone,
          title: 'iPhone / Attach',
          hint: 'Construire iOS exige macOS — mais attacher une app déjà installée fonctionne depuis Windows',
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              appBar: AppBar(
                title: const Text('iPhone / Attach'),
                backgroundColor: Brand.navy,
                foregroundColor: Colors.white,
              ),
              body: const AttachScreen(),
            ),
          )),
        ),
      ]),
    );
  }
}


class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.icon, required this.title, required this.hint, required this.onTap});

  final IconData icon;
  final String title;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF0F2F8),
      borderRadius: BorderRadius.circular(12),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: Brand.navy, child: Icon(icon, color: Colors.white, size: 20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.navy)),
        subtitle: Text(hint, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _StateChip extends StatelessWidget {
  const _StateChip({required this.state});

  final String state;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (state) {
      'device' => (Brand.ok, 'Autorisé'),
      'unauthorized' => (Brand.amber, 'Non autorisé'),
      'offline' => (Brand.bad, 'Hors ligne'),
      _ => (Brand.warn, state),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Flexible(child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11.5))),
    ]);
  }
}

class _StateBanner extends StatelessWidget {
  const _StateBanner({required this.devices});

  final List<DeviceEntry> devices;

  @override
  Widget build(BuildContext context) {
    final unauthorized = devices.any((d) => d.state == 'unauthorized');
    final offline = devices.any((d) => d.state == 'offline');
    if (!unauthorized && !offline) return const SizedBox.shrink();

    final messages = <String>[
      if (unauthorized)
        'Non autorisé : déverrouillez le téléphone et acceptez la fenêtre « Autoriser le débogage USB ? » (cochez « Toujours autoriser » pour ce PC), puis Actualiser.',
      if (offline)
        'Hors ligne : débranchez puis rebranchez le câble, ou exécutez « adb kill-server » puis « adb start-server » dans la Console.',
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Brand.amber.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Brand.amber.withValues(alpha: .5)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.info_outline, color: Brand.amberDeep, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final m in messages) Text(m, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B5400)))],
          ),
        ),
      ]),
    );
  }
}

class _DeviceTable extends StatelessWidget {
  const _DeviceTable({required this.devices, this.error, required this.loading});
  final List<DeviceEntry> devices;
  final String? error;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Panel(
      icon: Icons.devices_other,
      title: 'Appareils détectés (${devices.length})',
      trailing: loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : null,
      child: devices.isEmpty
          ? Text(error ?? 'Aucun appareil détecté. Branchez un téléphone (USB) ou connectez-en un en Wi-Fi, puis actualisez.',
              style: const TextStyle(color: Color(0xFF7A849E)))
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _StateBanner(devices: devices),
              Table(
                columnWidths: const {0: FlexColumnWidth(2.4), 1: FlexColumnWidth(2.6), 2: FlexColumnWidth(1.8), 3: FlexColumnWidth(1.6), 4: FlexColumnWidth(1.1)},
                children: [
                  TableRow(decoration: const BoxDecoration(color: Color(0xFFF0F2F8)), children: [
                    for (final h in ['Nom', 'Identifiant', 'Plateforme', 'État', 'Type'])
                      Padding(padding: const EdgeInsets.all(8), child: Text(h, style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.navy, fontSize: 12))),
                  ]),
                  for (final d in devices)
                    TableRow(children: [
                      Padding(padding: const EdgeInsets.all(8), child: Text(d.name)),
                      Padding(padding: const EdgeInsets.all(8), child: SelectableText(d.id, style: const TextStyle(fontFamily: 'Consolas', fontSize: 11.5))),
                      Padding(padding: const EdgeInsets.all(8), child: Text(d.platform, style: const TextStyle(fontSize: 11.5))),
                      Padding(padding: const EdgeInsets.all(8), child: _StateChip(state: d.state)),
                      Padding(padding: const EdgeInsets.all(8), child: Text(d.emulator ? 'Émul.' : 'Phys.', style: const TextStyle(fontSize: 12))),
                    ]),
                ],
              ),
            ]),
    );
  }
}
