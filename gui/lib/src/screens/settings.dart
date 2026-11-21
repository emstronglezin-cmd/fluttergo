import 'package:flutter/material.dart';

import '../brand.dart';
import '../state_scope.dart';
import '../widgets.dart';

/// Paramètres : où Flutter Go trouve son CLI, et ce qu'est ce produit.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _manualPath = TextEditingController();
  bool _applying = false;
  String? _applyError;
  bool? _applyOk;

  @override
  void dispose() {
    _manualPath.dispose();
    super.dispose();
  }

  Future<void> _applyManualPath() async {
    final state = AppStateScope.of(context);
    setState(() {
      _applying = true;
      _applyError = null;
      _applyOk = null;
    });
    final ok = await state.applyManualCliPath(_manualPath.text);
    if (!mounted) return;
    setState(() {
      _applying = false;
      _applyOk = ok;
      _applyError = ok
          ? null
          : 'Ce chemin ne répond pas à « --version ». Vérifiez qu’il pointe vers '
              'fluttergo.exe.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final detected = state.cliReady == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const ScreenHeader(
          title: 'Paramètres',
          subtitle: 'Détection du CLI, chemin manuel et informations produit.',
        ),
        Panel(
          icon: Icons.terminal,
          title: 'Flutter Go CLI',
          subtitle: 'L’interface pilote ce binaire ; il doit être installé sur ce poste.',
          trailing: FilledButton.icon(
            onPressed: state.probing ? null : state.probeCli,
            icon: state.probing ? const InlineSpinner(size: 14) : const Icon(Icons.radar),
            label: Text(state.probing ? 'Détection…' : 'Redétecter'),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            InfoRow(
              label: 'État',
              value: detected ? 'Détecté' : (state.probing ? 'Détection en cours…' : 'Introuvable'),
            ),
            InfoRow(label: 'Version', value: state.cliVersion),
            if (state.cliPath.isNotEmpty) ...[
              InfoRow(label: 'Chemin', value: state.cliPath, mono: true, copyable: true),
              InfoRow(label: 'Détection via', value: state.cliSource),
            ],
            if (!detected && !state.probing && state.cliError != null) ...[
              const SizedBox(height: 10),
              Callout(tone: CalloutTone.warning, message: state.cliError!),
            ],
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 6),
            const Text('Chemin manuel',
                style: TextStyle(fontWeight: FontWeight.w800, color: Brand.navy, fontSize: 13)),
            const SizedBox(height: 4),
            const Text(
              'À utiliser si le CLI est installé ailleurs que dans le PATH. Le chemin est '
              'vérifié réellement avant d’être retenu.',
              style: TextStyle(fontSize: 12, color: Brand.inkSoft, height: 1.4),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _manualPath,
                  decoration: const InputDecoration(
                    hintText: r'C:\Users\vous\AppData\Local\Programs\FlutterGo\fluttergo.exe',
                  ),
                  onSubmitted: (_) => _applyManualPath(),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _applying ? null : _applyManualPath,
                child: _applying
                    ? const InlineSpinner(size: 14)
                    : const Text('Vérifier et appliquer'),
              ),
            ]),
            if (_applyOk == true || _applyError != null) ...[
              const SizedBox(height: 10),
              Callout(
                tone: _applyOk == true ? CalloutTone.success : CalloutTone.error,
                message: _applyOk == true
                    ? 'CLI validé et configuré : ${state.cliVersion}'
                    : _applyError!,
              ),
            ],
          ]),
        ),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Panel(
              icon: Icons.info_outline,
              title: 'À propos',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Image.asset('assets/brand/fluttergo_mark.png', width: 44, height: 44),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Flutter Go Desktop',
                          style: TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w800, color: Brand.navy)),
                      Text('Centre de contrôle pour le développement Flutter',
                          style: TextStyle(fontSize: 11.5, color: Brand.inkSoft)),
                    ]),
                  ),
                ]),
                const SizedBox(height: 14),
                const InfoRow(label: 'Version', value: 'v${Brand.appVersion}'),
                const InfoRow(label: 'Interface', value: 'Flutter for Windows'),
                const InfoRow(label: 'CLI associé', value: 'fluttergo'),
                const SizedBox(height: 10),
                const Text(
                  'Flutter Go est un outil indépendant, sans lien avec Google. Il pilote le SDK '
                  'Flutter officiel sans le modifier ni le remplacer.',
                  style: TextStyle(fontSize: 12, color: Brand.inkSoft, height: 1.45),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Panel(
              icon: Icons.gavel_outlined,
              title: 'Licence & attributions',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Flutter Go est distribué sous licence MIT.',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                SizedBox(height: 8),
                Text(
                  'Le texte complet de la licence est installé avec l’application '
                  '(LICENSE.txt, dans le dossier d’installation) et publié dans le dépôt.',
                  style: TextStyle(fontSize: 12, color: Brand.inkSoft, height: 1.45),
                ),
                SizedBox(height: 12),
                Divider(),
                SizedBox(height: 6),
                Text('Composants tiers',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Brand.navy)),
                SizedBox(height: 6),
                Text(
                  'Flutter et Dart (BSD-3-Clause), paquets Flutter (qr_flutter, file_selector) '
                  'sous licence BSD. Les attributions complètes accompagnent le code source.',
                  style: TextStyle(fontSize: 12, color: Brand.inkSoft, height: 1.45),
                ),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }
}
