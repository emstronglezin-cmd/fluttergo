import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../state_scope.dart';
import '../widgets.dart';

enum _Filter { all, info, warn, error }

/// Console intégrée : suivez toutes les opérations sans ouvrir un terminal.
class ConsoleScreen extends StatefulWidget {
  const ConsoleScreen({super.key});

  @override
  State<ConsoleScreen> createState() => _ConsoleScreenState();
}

class _ConsoleScreenState extends State<ConsoleScreen> {
  _Filter _filter = _Filter.all;

  bool _keep(LogEntry e) => switch (_filter) {
        _Filter.all => true,
        _Filter.info => e.level == LogLevel.info || e.level == LogLevel.command || e.level == LogLevel.success,
        _Filter.warn => e.level == LogLevel.warn,
        _Filter.error => e.level == LogLevel.error,
      };

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final entries = state.logs.where(_keep).toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Console', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
              Text('Historique temps réel de toutes les opérations.', style: TextStyle(color: Color(0xFF7A849E))),
            ]),
          ),
          SegmentedButton<_Filter>(
            segments: const [
              ButtonSegment(value: _Filter.all, label: Text('Tous')),
              ButtonSegment(value: _Filter.info, label: Text('Infos')),
              ButtonSegment(value: _Filter.warn, label: Text('Avert.')),
              ButtonSegment(value: _Filter.error, label: Text('Erreurs')),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
          const SizedBox(width: 10),
          IconButton.filledTonal(
            tooltip: 'Copier les logs',
            onPressed: entries.isEmpty ? null : () {
              Clipboard.setData(ClipboardData(text: entries.map((e) => e.message).join('\n')));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Logs copiés dans le presse-papier')));
            },
            icon: const Icon(Icons.copy_all),
          ),
          IconButton.filledTonal(
            tooltip: 'Effacer',
            onPressed: state.logs.isEmpty ? null : state.clearLogs,
            icon: const Icon(Icons.delete_outline),
          ),
        ]),
        const SizedBox(height: 14),
        Expanded(
          child: entries.isEmpty
              ? const Center(child: Text('Console vide — les opérations apparaîtront ici.', style: TextStyle(color: Color(0xFF9AA3BD))))
              : Panel(
                  icon: Icons.terminal,
                  title: 'Sortie (${entries.length} lignes)',
                  child: LogView(entries: entries, maxLines: 500),
                ),
        ),
      ]),
    );
  }
}
