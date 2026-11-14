import 'package:flutter/material.dart';

import 'brand.dart';
import 'cli/cli_models.dart';
import 'cli/cli_service.dart';

/// Status dot + label (ready / warning / failure / unknown).
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.severity});
  final CheckSeverity severity;

  @override
  Widget build(BuildContext context) {
    final (color, label) = switch (severity) {
      CheckSeverity.ok => (Brand.ok, 'OK'),
      CheckSeverity.warning => (Brand.amber, 'Attention'),
      CheckSeverity.failure => (Brand.bad, 'Échec'),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 8),
      Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
    ]);
  }
}

/// White rounded panel with a title row (icon + title + trailing).
class Panel extends StatelessWidget {
  const Panel({super.key, this.icon, required this.title, this.trailing, required this.child, this.padding});

  final IconData? icon;
  final String title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Row(children: [
                if (icon != null) ...[Icon(icon, color: Brand.navy), const SizedBox(width: 10)],
                Flexible(
                  child: Text(title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Brand.navy)),
                ),
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ]),
          const SizedBox(height: 12),
          child,
        ]),
      ),
    );
  }
}

/// Scrollable terminal-style log view fed by an AppState (or a local list).
class LogView extends StatelessWidget {
  const LogView({super.key, required this.entries, this.maxLines = 300});

  final List<LogEntry> entries;
  final int maxLines;

  Color _color(LogLevel l) => switch (l) {
        LogLevel.command => Brand.amber,
        LogLevel.success => Brand.ok,
        LogLevel.warn => Brand.warn,
        LogLevel.error => Brand.bad,
        LogLevel.info => const Color(0xFFC6CEE6),
      };

  String _prefix(LogLevel l) => switch (l) {
        LogLevel.command => '\$',
        LogLevel.success => '✓',
        LogLevel.warn => '⚠',
        LogLevel.error => '✗',
        LogLevel.info => '·',
      };

  @override
  Widget build(BuildContext context) {
    final shown = entries.length > maxLines ? entries.sublist(entries.length - maxLines) : entries;
    return Container(
      decoration: BoxDecoration(color: Brand.navyDeep, borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.all(12),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const ClampingScrollPhysics(),
        itemCount: shown.length,
        itemBuilder: (context, i) {
          final e = shown[i];
          return SelectableText(
            '${_prefix(e.level)} ${e.message}',
            style: TextStyle(fontFamily: 'Consolas', fontSize: 12.5, height: 1.35, color: _color(e.level)),
          );
        },
      ),
    );
  }
}

/// "CLI not found" empty state shown when the binary cannot be resolved.
class CliMissingBanner extends StatelessWidget {
  const CliMissingBanner({super.key, required this.error, required this.onRetry});

  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Panel(
      icon: Icons.error_outline,
      title: 'Flutter Go CLI introuvable',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(error ?? 'Exécutable fluttergo non détecté.'),
        const SizedBox(height: 8),
        const Text('Installez Flutter Go (Windows : installateur officiel — le CLI est ajouté au PATH), '
            'puis cliquez sur « Redétecter ».'),
        const SizedBox(height: 10),
        FilledButton(onPressed: onRetry, child: const Text('Redétecter')),
      ]),
    );
  }
}
