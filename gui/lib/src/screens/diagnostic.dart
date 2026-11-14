import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_models.dart';
import '../state_scope.dart';
import '../widgets.dart';

/// « LANCER LE DIAGNOSTIC » — exécutable en un clic.
class DiagnosticScreen extends StatelessWidget {
  const DiagnosticScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    if (state.cliReady == false) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: CliMissingBanner(error: state.cliError, onRetry: state.probeCli),
      );
    }

    final d = state.doctor;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Diagnostic', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
              Text('Analyse réelle de votre environnement (fluttergo doctor --json).',
                  style: TextStyle(color: Colors.grey.shade600)),
            ]),
          ),
          FilledButton.icon(
            onPressed: state.doctorRunning ? null : state.runDoctor,
            icon: state.doctorRunning
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.play_arrow),
            label: Text(state.doctorRunning ? 'En cours…' : 'LANCER LE DIAGNOSTIC'),
          ),
        ]),
        const SizedBox(height: 16),
        if (state.doctorRunning && d == null)
          const LinearProgressIndicator(minHeight: 3, color: Brand.amber),
        if (d == null && !state.doctorRunning)
          Panel(
            icon: Icons.monitor_heart_outlined,
            title: 'Démarrage en attente',
            child: const Text('Cliquez sur « LANCER LE DIAGNOSTIC » : Flutter Go vérifie le CLI, Flutter, Dart, ADB, le SDK Android, Java, Git et l’iOS toolchain (optionnel hors macOS).'),
          ),
        if (d != null) ...[
          _VerdictBanner(report: d),
          const SizedBox(height: 14),
          for (final c in d.checks) _CheckCard(check: c),
        ],
      ]),
    );
  }
}

class _VerdictBanner extends StatelessWidget {
  const _VerdictBanner({required this.report});
  final DoctorReport report;

  @override
  Widget build(BuildContext context) {
    final ok = report.ok;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ok ? Brand.ok.withValues(alpha: .14) : Brand.bad.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ok ? Brand.ok : Brand.bad),
      ),
      child: Row(children: [
        Icon(ok ? Icons.check_circle : Icons.error_outline, size: 30, color: ok ? const Color(0xFF1E9E57) : Brand.bad),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            ok
                ? 'Environnement opérationnel. Les fonctionnalités correspondant à votre plateforme sont disponibles.'
                : '${report.failures} problème(s) à corriger. Les lignes rouges ci-dessous indiquent quoi installer ou configurer.',
            style: const TextStyle(fontWeight: FontWeight.w600, color: Brand.ink),
          ),
        ),
      ]),
    );
  }
}

class _CheckCard extends StatelessWidget {
  const _CheckCard({required this.check});
  final DoctorCheck check;

  @override
  Widget build(BuildContext context) {
    final hint = check.ok
        ? null
        : !check.optional
            ? 'Action : installez/configurez « ${check.name} » puis relancez le diagnostic.'
            : 'Avertissement optionnel — aucune action requise pour Android/Web.';
    return Card(
      child: ListTile(
        leading: StatusDot(severity: check.severity),
        title: Text(check.name, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text([check.detail, if (hint != null) hint].join('\n')),
      ),
    );
  }
}
