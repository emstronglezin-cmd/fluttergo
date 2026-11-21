import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../state_scope.dart';
import '../widgets.dart';

enum _Filter { all, info, warn, error }

/// Console : historique de toutes les opérations, filtrable et copiable.
///
/// Deux sources sont réunies ici : les opérations globales (diagnostic,
/// détection, commandes) et la sortie de la session d'exécution en cours.
/// C'est le même contenu que les journaux du CLI, sans terminal à ouvrir.
class ConsoleScreen extends StatefulWidget {
  const ConsoleScreen({super.key});

  @override
  State<ConsoleScreen> createState() => _ConsoleScreenState();
}

class _ConsoleScreenState extends State<ConsoleScreen> {
  _Filter _filter = _Filter.all;
  bool _includeSession = true;

  bool _keep(LogEntry entry) => switch (_filter) {
        _Filter.all => true,
        _Filter.info => entry.level == LogLevel.info ||
            entry.level == LogLevel.command ||
            entry.level == LogLevel.success,
        _Filter.warn => entry.level == LogLevel.warn,
        _Filter.error => entry.level == LogLevel.error,
      };

  Future<void> _copy(List<LogEntry> entries) async {
    final text = entries
        .map((e) => '[${e.level.name.toUpperCase()}] ${e.message}')
        .join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${entries.length} ligne(s) copiées dans le presse-papiers.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final session = state.runController.lines;
    final entries = <LogEntry>[
      ...state.logs,
      if (_includeSession && session.isNotEmpty) ...[
        LogEntry(LogLevel.command, '--- Session en cours (Projet Flutter) ---'),
        ...session,
      ],
    ].where(_keep).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ScreenHeader(
          title: 'Console',
          subtitle: '${entries.length} ligne(s) affichée(s) · ${state.logs.length} opération(s) '
              'enregistrée(s)',
          actions: [
            SegmentedButton<_Filter>(
              segments: const [
                ButtonSegment(value: _Filter.all, label: Text('Tout')),
                ButtonSegment(value: _Filter.info, label: Text('Infos')),
                ButtonSegment(value: _Filter.warn, label: Text('Alertes')),
                ButtonSegment(value: _Filter.error, label: Text('Erreurs')),
              ],
              selected: {_filter},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _filter = s.first),
            ),
            OutlinedButton.icon(
              onPressed: entries.isEmpty ? null : () => _copy(entries),
              icon: const Icon(Icons.copy_all, size: 17),
              label: const Text('Copier'),
            ),
            OutlinedButton.icon(
              onPressed: state.logs.isEmpty ? null : state.clearLogs,
              icon: const Icon(Icons.delete_outline, size: 17),
              label: const Text('Effacer'),
            ),
          ],
        ),
        Row(children: [
          Switch(
            value: _includeSession,
            onChanged: (v) => setState(() => _includeSession = v),
          ),
          const SizedBox(width: 8),
          const Text('Inclure la session d’exécution',
              style: TextStyle(fontSize: 12.5, color: Brand.inkSoft)),
          const Spacer(),
          if (state.runController.isRunning)
            Row(children: [
              const Icon(Icons.bolt, size: 15, color: Brand.amber),
              const SizedBox(width: 5),
              Text('Session active : ${state.runController.projectName ?? 'projet'}',
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            ]),
        ]),
        const SizedBox(height: 10),
        Expanded(
          child: entries.isEmpty
              ? const Card(
                  child: EmptyState(
                    icon: Icons.terminal,
                    title: 'Console vide',
                    message: 'Les opérations lancées depuis Flutter Go (diagnostic, détection '
                        'des appareils, connexions, partage, exécution) apparaîtront ici.',
                  ),
                )
              : LogView(entries: entries, maxLines: 1000),
        ),
      ]),
    );
  }
}
