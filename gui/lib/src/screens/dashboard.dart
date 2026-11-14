import 'package:flutter/material.dart';

import '../brand.dart';
import '../state_scope.dart';
import '../widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenScreen});

  final void Function(int index) onOpenScreen;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final d = state.doctor;
    final okChecks = d?.checks.where((c) => c.ok).length ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Bienvenue', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
        const SizedBox(height: 4),
        Text('Votre environnement Flutter Go en un coup d’œil.',
            style: TextStyle(color: Colors.grey.shade600)),
        const SizedBox(height: 18),
        Row(children: [
          _Kpi(
            title: 'Diagnostic',
            value: d == null ? '—' : '$okChecks/${d.checks.length}',
            hint: d == null ? 'pas encore lancé' : (d.ok ? 'tout est prêt' : '${d.failures} échec(s)'),
            icon: Icons.monitor_heart,
            color: d == null ? Brand.warn : (d.ok ? Brand.ok : Brand.bad),
            onTap: () => onOpenScreen(1),
          ),
          const SizedBox(width: 14),
          _Kpi(
            title: 'Appareils',
            value: '${state.devices.length}',
            hint: state.devices.isEmpty ? 'aucun détecté' : 'détecté(s)',
            icon: Icons.devices_other,
            color: Brand.navy,
            onTap: () => onOpenScreen(2),
          ),
          const SizedBox(width: 14),
          _Kpi(
            title: 'Console',
            value: '${state.logs.length}',
            hint: 'lignes d’opération',
            icon: Icons.terminal,
            color: Brand.navy,
            onTap: () => onOpenScreen(8),
          ),
        ]),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 3,
            child: Panel(
              icon: Icons.rocket_launch,
              title: 'Démarrage rapide',
              child: Column(children: [
                _Quick(icon: Icons.monitor_heart, label: 'Lancer le diagnostic automatique', onTap: () => onOpenScreen(1)),
                _Quick(icon: Icons.cable, label: 'Connecter mon téléphone (USB ou sans fil)', onTap: () => onOpenScreen(2)),
                _Quick(icon: Icons.folder_open, label: 'Ouvrir un projet Flutter et lancer l’app', onTap: () => onOpenScreen(3)),
                _Quick(icon: Icons.qr_code_2, label: 'Partager l’app via QR code', onTap: () => onOpenScreen(6)),
                _Quick(icon: Icons.groups, label: 'Travailler en équipe sur un appareil', onTap: () => onOpenScreen(7)),
              ]),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            flex: 2,
            child: Panel(
              icon: Icons.info_outline,
              title: 'Flutter Go Desktop',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(state.cliReady == true ? 'CLI : ${state.cliVersion}' : 'CLI en cours de détection…'),
                const SizedBox(height: 6),
                Text('Détection via : ${state.cliSource}', style: const TextStyle(fontSize: 12, color: Color(0xFF7A849E))),
                const SizedBox(height: 10),
                const Text('États possibles : en attente, chargement, connexion en cours, connecté, déconnecté, erreur — chaque écran affiche le sien.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF5A6480))),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: state.cliReady == true ? () { state.runDoctor(); } : null,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Lancer le diagnostic'),
                ),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.title, required this.value, required this.hint, required this.icon, required this.color, required this.onTap});
  final String title, value, hint;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: color.withValues(alpha: .15), borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: color)),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 12, color: Color(0xFF7A849E))),
                Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Brand.navy, height: 1.1)),
                Text(hint, style: const TextStyle(fontSize: 11, color: Color(0xFF9AA3BD))),
              ])),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: const Color(0xFFF0F2F8),
        borderRadius: BorderRadius.circular(10),
        child: ListTile(
          dense: true,
          leading: Icon(icon, color: Brand.navy),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: Brand.ink)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      ),
    );
  }
}
