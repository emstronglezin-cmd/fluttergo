import 'dart:async';

import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../state_scope.dart';
import '../widgets.dart';

/// iPhone / Attach : se connecter à une app déjà installée (après une
/// installation initiale depuis macOS) et développer depuis Windows.
class AttachScreen extends StatefulWidget {
  const AttachScreen({super.key});

  @override
  State<AttachScreen> createState() => _AttachScreenState();
}

class _AttachScreenState extends State<AttachScreen> {
  CliRun? _run;
  final List<LogEntry> _lines = [];
  bool _busy = false;

  Future<void> _attach() async {
    final state = AppStateScope.of(context);
    setState(() {
      _busy = true;
      _lines.clear();
    });
    state.log(LogLevel.command, 'fluttergo attach');
    try {
      final run = await state.svc.start(['attach']);
      _run = run;
      run.lines.listen((line) {
        setState(() => _lines.add(LogEntry(LogLevel.info, line)));
        state.log(LogLevel.info, line);
      });
      final code = await run.exitCode;
      state.log(code == 0 ? LogLevel.success : LogLevel.warn, 'Attach terminée (exit $code).');
    } catch (e) {
      state.log(LogLevel.error, 'attach : $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    final run = _run;
    if (run == null) return;
    final state = AppStateScope.of(context);
    state.svc.writeLine(run, 'q');
    try {
      await run.exitCode.timeout(const Duration(seconds: 6));
    } catch (_) {
      await state.svc.stop(run);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('iPhone / Attach', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
        const Text('Après une installation initiale depuis macOS, devenez autonome depuis Windows.', style: TextStyle(color: Color(0xFF7A849E))),
        const SizedBox(height: 16),
        Panel(
          icon: Icons.verified_user_outlined,
          title: 'Ce qui est possible — et ce qui ne l’est pas',
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Badge(ok: true, text: 'Développer au quotidien depuis Windows : attach + Hot Reload sur l’iPhone, via Wi-Fi.'),
            SizedBox(height: 6),
            _Badge(ok: true, text: 'Découverte automatique de l’app si elle est lancée sur le réseau local.'),
            SizedBox(height: 6),
            _Badge(ok: false, text: 'Compiler ou signer une app iOS depuis Windows : IMPOSÉ par Apple (macOS + Xcode obligatoires), une fois par projet.'),
            SizedBox(height: 6),
            _Badge(ok: false, text: 'Installer une NOUVELLE app sur l’iPhone depuis Windows : impossible — voir l’installation depuis le Mac.'),
            SizedBox(height: 12),
            Text('Compte Apple : gratuit = app valable 7 jours ; compte développeur (99 \$/an) = 365 jours.', style: TextStyle(fontSize: 12.5, color: Color(0xFF7A849E))),
          ]),
        ),
        const SizedBox(height: 14),
        Panel(
          icon: Icons.phone_iphone,
          title: 'Attach',
          trailing: _run?.isRunning == true
              ? TextButton.icon(onPressed: _stop, icon: const Icon(Icons.stop_circle_outlined), label: const Text('Arrêter'))
              : FilledButton.icon(onPressed: _busy ? null : _attach, icon: const Icon(Icons.link), label: const Text('Détecter et se connecter à l’app')),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('L’app doit être déjà installée et lancée sur l’iPhone (install initiale depuis le Mac), PC et iPhone sur le même Wi-Fi.'),
            const SizedBox(height: 6),
            const Text('Si rien n’est détecté automatiquement, utilisez « fluttergo attach <deviceId> » en console avec l’id affiché par flutter devices.', style: TextStyle(fontSize: 12, color: Color(0xFF7A849E))),
          ]),
        ),
        const SizedBox(height: 12),
        if (_lines.isNotEmpty) LogView(entries: _lines, maxLines: 250),
      ]),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.ok, required this.text});
  final bool ok;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = ok ? const Color(0xFF1E9E57) : Brand.bad;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(ok ? Icons.check_circle : Icons.cancel, color: color, size: 19),
      const SizedBox(width: 10),
      Expanded(child: Text(text)),
    ]);
  }
}
