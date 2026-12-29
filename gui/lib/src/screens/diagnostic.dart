import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_models.dart';
import '../doctor_guidance.dart';
import '../state.dart';
import '../state_scope.dart';
import '../widgets.dart';

/// Diagnostic : exécute `fluttergo doctor --json` et traduit chaque résultat.
///
/// Pour chaque contrôle en échec, l'écran affiche la cause détectée, ce que
/// cela empêche et l'action à mener. Seules les actions dont Flutter Go
/// maîtrise réellement l'effet sont proposées en un clic ; les autres sont
/// données comme commande à copier, jamais exécutées à votre place.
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

    final report = state.doctor;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ScreenHeader(
          title: 'Diagnostic',
          subtitle: report == null
              ? 'Aucune mesure effectuée pour l’instant.'
              : 'Mesuré ${_timeLabel(state.doctorRanAt)} · source : fluttergo doctor',
          actions: [
            FilledButton.icon(
              onPressed: state.doctorRunning ? null : () => state.runDoctor(),
              icon: state.doctorRunning
                  ? const InlineSpinner(size: 15)
                  : const Icon(Icons.play_arrow),
              label: Text(state.doctorRunning ? 'Analyse en cours…' : 'Lancer le diagnostic'),
            ),
          ],
        ),
        if (state.doctorRunning) const LinearProgressIndicator(minHeight: 3, color: Brand.amber),
        if (state.doctorError != null) ...[
          Callout(tone: CalloutTone.error, title: 'Diagnostic impossible', message: state.doctorError!),
          const SizedBox(height: 14),
        ],
        if (report == null && !state.doctorRunning)
          const Panel(
            icon: Icons.monitor_heart_outlined,
            title: 'Ce que vérifie le diagnostic',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                'Flutter Go interroge les outils réellement installés sur ce poste. '
                'Rien n’est supposé : chaque ligne est le résultat d’une commande.',
                style: TextStyle(fontSize: 13, color: Brand.inkSoft, height: 1.45),
              ),
              SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                Tag(label: 'SDK Flutter', icon: Icons.check),
                Tag(label: 'Dart', icon: Icons.check),
                Tag(label: 'ADB', icon: Icons.check),
                Tag(label: 'SDK Android', icon: Icons.check),
                Tag(label: 'Java (JDK)', icon: Icons.check),
                Tag(label: 'Git', icon: Icons.check),
                Tag(label: 'Toolchain iOS', icon: Icons.check),
              ]),
              SizedBox(height: 16),
              Callout(
                tone: CalloutTone.info,
                message: 'Le contrôle « Toolchain iOS » est volontairement optionnel hors '
                    'macOS : Apple impose Xcode pour compiler une app iOS.',
              ),
            ]),
          ),
        if (report != null) ...[
          _Verdict(report: report),
          const SizedBox(height: 14),
          for (final check in report.checks) ...[
            _CheckCard(check: check),
            const SizedBox(height: 10),
          ],
        ],
      ]),
    );
  }

  static String _timeLabel(DateTime? at) {
    if (at == null) return 'à l’instant';
    final diff = DateTime.now().difference(at);
    if (diff.inSeconds < 60) return 'il y a ${diff.inSeconds} s';
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    return 'à ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.report});

  final DoctorReport report;

  @override
  Widget build(BuildContext context) {
    final okCount = report.checks.where((c) => c.ok).length;
    final tone = report.ok
        ? CalloutTone.success
        : (report.failures > 0 ? CalloutTone.error : CalloutTone.warning);
    final title = report.ok
        ? 'Environnement opérationnel'
        : (report.failures > 0
            ? '${report.failures} contrôle(s) bloquant(s)'
            : 'Aucun blocage, ${report.warnings} alerte(s)');
    final message = report.ok
        ? 'Les $okCount contrôles passent : le développement Flutter, la connexion des '
            'appareils et la compilation d’APK sont disponibles sur ce poste.'
        : 'Les contrôles en rouge empêchent au moins une fonctionnalité. Les contrôles '
            'en ambre sont optionnels pour votre usage actuel.';
    return Callout(tone: tone, title: title, message: message);
  }
}

/// Carte d'un contrôle : état, détail mesuré, conséquence, actions.
class _CheckCard extends StatefulWidget {
  const _CheckCard({required this.check});

  final DoctorCheck check;

  @override
  State<_CheckCard> createState() => _CheckCardState();
}

class _CheckCardState extends State<_CheckCard> {
  bool _busy = false;
  String? _result;
  bool _resultOk = false;

  Future<void> _runFix(DoctorFix fix, AppState state) async {
    final executable = fix.command!.split(' ').first;
    final args = fix.command!.split(' ').skip(1).toList();
    setState(() {
      _busy = true;
      _result = null;
    });
    final outcome = await state.runOnce(executable, args);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _resultOk = outcome.code == 0;
      _result = outcome.code == 0
          ? '${fix.label} : terminé. Relancez le diagnostic pour vérifier.'
          : '${fix.label} : échec (${outcome.output.isEmpty ? 'aucune sortie' : outcome.output.split('\n').first}).';
    });
    if (outcome.code == 0) await state.runDoctor(verbose: false);
  }

  @override
  Widget build(BuildContext context) {
    final check = widget.check;
    final state = AppStateScope.of(context);
    final help = guidanceFor(check.name);
    final tone = check.severity == CheckSeverity.ok
        ? Brand.ok
        : (check.severity == CheckSeverity.warning ? Brand.warn : Brand.bad);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(color: tone.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(
                check.ok
                    ? Icons.check
                    : (check.severity == CheckSeverity.warning
                        ? Icons.priority_high
                        : Icons.close),
                size: 17,
                color: tone,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(check.name,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Brand.navy)),
            ),
            if (!check.ok)
              Tag(
                label: check.optional ? 'Optionnel' : 'Requis',
                color: check.optional ? Brand.warn : Brand.bad,
              ),
            const SizedBox(width: 8),
            StatusDot(severity: check.severity),
          ]),
          const SizedBox(height: 10),
          SelectableText(
            check.detail.isEmpty ? 'Aucun détail renvoyé par le CLI.' : check.detail,
            style: const TextStyle(fontSize: 12.5, color: Brand.ink, fontFamily: 'Consolas', height: 1.45),
          ),
          if (!check.ok) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Brand.paper,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Brand.line),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.info_outline, size: 16, color: Brand.inkSoft),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(help.impact,
                      style: const TextStyle(fontSize: 12.5, color: Brand.inkSoft, height: 1.45)),
                ),
              ]),
            ),
            if (help.fixes.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('Comment corriger',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Brand.navy)),
              const SizedBox(height: 6),
              for (final fix in help.fixes) _FixRow(fix: fix, onRun: _busy ? null : () => _runFix(fix, state)),
            ],
            if (_busy) ...[
              const SizedBox(height: 10),
              const Row(children: [
                InlineSpinner(size: 14, color: Brand.navy),
                SizedBox(width: 9),
                Text('Exécution en cours…', style: TextStyle(fontSize: 12.5, color: Brand.inkSoft)),
              ]),
            ],
            if (_result != null) ...[
              const SizedBox(height: 10),
              Callout(
                tone: _resultOk ? CalloutTone.success : CalloutTone.error,
                message: _result!,
              ),
            ],
          ],
        ]),
      ),
    );
  }
}

/// Une action corrective : description, commande exacte, boutons.
class _FixRow extends StatelessWidget {
  const _FixRow({required this.fix, required this.onRun});

  final DoctorFix fix;
  final VoidCallback? onRun;

  @override
  Widget build(BuildContext context) {
    final command = fix.command ?? '';
    final isUrl = command.startsWith('http');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.arrow_right, size: 18, color: Brand.inkFaint),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(fix.label,
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Brand.ink)),
            Text(fix.detail,
                style: const TextStyle(fontSize: 12, color: Brand.inkSoft, height: 1.4)),
            if (command.isNotEmpty) ...[
              const SizedBox(height: 5),
              Row(children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: Brand.navyDeep,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      command,
                      style: const TextStyle(
                          fontFamily: 'Consolas', fontSize: 11.5, color: Color(0xFFC6CEE6)),
                    ),
                  ),
                ),
                CopyButton(text: command, compact: true, label: isUrl ? 'Copier le lien' : 'Copier la commande'),
              ]),
            ],
          ]),
        ),
        if (fix.automatic && !isUrl)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: FilledButton.tonal(
              onPressed: onRun,
              child: Text(fix.label),
            ),
          ),
      ]),
    );
  }
}
