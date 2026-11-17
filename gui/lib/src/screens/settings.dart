import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../brand.dart';
import '../state_scope.dart';
import '../widgets.dart';

/// Paramètres : détection/chemin du CLI, version, à propos.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _manualPath = TextEditingController();

  @override
  void dispose() {
    _manualPath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Paramètres', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
        const SizedBox(height: 16),
        Panel(
          icon: Icons.settings_ethernet,
          title: 'Flutter Go CLI',
          trailing: FilledButton.icon(
            onPressed: state.probing ? null : state.probeCli,
            icon: state.probing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.radar),
            label: Text(state.probing ? 'Détection…' : 'Redétecter'),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Row('État', state.cliReady == true ? 'Détecté' : state.probing ? 'Détection…' : 'Introuvable'),
            _Row('Version', state.cliVersion),
            _Row('Chemin', state.cliPath.isEmpty ? '—' : state.cliPath),
            _Row('Détection via', state.cliSource),
            if (state.cliPath.isNotEmpty) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Clipboard.setData(ClipboardData(text: state.cliPath)),
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copier le chemin du CLI'),
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Divider(),
            const Text('Chemin manuel (prioritaire)', style: TextStyle(fontWeight: FontWeight.w800, color: Brand.navy)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: TextField(controller: _manualPath, decoration: const InputDecoration(hintText: r'C:\…\fluttergo.exe'))),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  final p = _manualPath.text.trim();
                  if (p.isNotEmpty) {
                    state.svc.resolved = (p, 'réglage (à appliquer)');
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Chemin enregistré — cliquez Redétecter.')));
                  }
                },
                child: const Text('Appliquer'),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 14),
        const Panel(
          icon: Icons.info_outline,
          title: 'À propos',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Flutter Go Desktop ${Brand.appVersion}'),
            Text('Licence MIT — open source.'),
            SizedBox(height: 6),
            Text('Flutter Go pilote le SDK Flutter officiel ; il ne le remplace pas. '
                'L’installation initiale iOS exige macOS (contrainte Apple).',
                style: TextStyle(color: Color(0xFF7A849E))),
          ]),
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 125, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF7A849E)))),
          Expanded(child: SelectableText(value)),
        ]),
      );
}
