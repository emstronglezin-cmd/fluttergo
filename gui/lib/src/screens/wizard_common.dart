import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../state.dart';

/// Étape numérotée partagée par les assistants USB et Wi-Fi.
class WizardStep extends StatelessWidget {
  const WizardStep({super.key, required this.n, required this.text});
  final int n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2.5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(color: Brand.amber, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text('$n', style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.navy, fontSize: 12)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ]),
      );
}

/// Lance `fluttergo <args>` en temps réel, alimente [log] et rafraîchit
/// la liste des appareils à la fin. Jamais de commande construite à partir
/// d'une chaîne shell — les arguments sont passés en liste au processus.
Future<void> runWizardFlow({
  required AppState state,
  required List<String> args,
  required ValueNotifier<List<String>> log,
  required void Function(bool busy) setBusy,
  String? stdinLine,
}) async {
  setBusy(true);
  log.value = [...log.value, '\$ fluttergo ${args.join(' ')}'];
  try {
    final run = await state.svc.start(args);
    run.lines.listen((line) {
      log.value = [...log.value, line];
      state.log(LogLevel.info, line);
    });
    if (stdinLine != null) state.svc.writeLine(run, stdinLine);
    final code = await run.exitCode;
    state.log(code == 0 ? LogLevel.success : LogLevel.warn,
        'fluttergo ${args.join(' ')} → exit $code');
    await state.refreshDevices();
  } catch (e) {
    state.log(LogLevel.error, 'Erreur : $e');
    log.value = [...log.value, '✗ $e'];
  } finally {
    setBusy(false);
  }
}
