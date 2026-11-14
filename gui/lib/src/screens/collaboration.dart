import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../state.dart';
import '../state_scope.dart';
import '../widgets.dart';

/// Collaboration : Host (appareil partagé) et Join (coéquipier).
class CollaborationScreen extends StatefulWidget {
  const CollaborationScreen({super.key});

  @override
  State<CollaborationScreen> createState() => _CollaborationScreenState();
}

class _CollaborationScreenState extends State<CollaborationScreen> {
  final _ip = TextEditingController();
  final _port = TextEditingController(text: '8511');
  final _token = TextEditingController();
  bool _watch = false;

  CliRun? _hostRun;
  CliRun? _joinRun;
  final List<LogEntry> _lines = [];
  String? _hostToken;
  String? _hostEndpoint;
  bool _busy = false;

  @override
  void dispose() {
    _ip.dispose();
    _port.dispose();
    _token.dispose();
    super.dispose();
  }

  void _attach(CliRun run, AppState state, {void Function(String line)? onLine}) {
    run.lines.listen((line) {
      setState(() => _lines.add(LogEntry(LogLevel.info, line)));
      state.log(LogLevel.info, line);
      onLine?.call(line);
    });
  }

  Future<void> _startHost() async {
    final state = AppStateScope.of(context);
    final path = state.runController.projectPath;
    setState(() => _busy = true);
    state.log(LogLevel.command, 'fluttergo host  (${path ?? 'dossier courant'})');
    try {
      final run = await state.svc.start(['host', '--all'], workingDirectory: path);
      _hostRun = run;
      _attach(run, state, onLine: (line) {
        // The CLI prints a line like: fluttergo join 192.168.1.5:51234 --token AbCdEf123456
        final m = RegExp(r'join\s+([\d.]+):(\d+)\s+--token\s+(\S+)').firstMatch(line);
        if (m != null) {
          setState(() {
            _hostEndpoint = '${m.group(1)}:${m.group(2)}';
            _hostToken = m.group(3);
          });
        }
      });
      final code = await run.exitCode;
      state.log(code == 0 ? LogLevel.success : LogLevel.warn, 'Session hôte terminée (exit $code).');
    } catch (e) {
      state.log(LogLevel.error, 'host : $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stopHost() async {
    final run = _hostRun;
    if (run == null) return;
    final state = AppStateScope.of(context);
    state.svc.writeLine(run, 'q');
    try {
      await run.exitCode.timeout(const Duration(seconds: 8));
    } catch (_) {
      await state.svc.stop(run);
    }
  }

  Future<void> _join() async {
    final state = AppStateScope.of(context);
    final endpoint = '${_ip.text.trim()}:${_port.text.trim()}';
    final args = ['join', endpoint, '--token', _token.text.trim()];
    if (_watch) args.add('--watch');
    setState(() => _busy = true);
    state.log(LogLevel.command, 'fluttergo ${args.join(' ')}');
    try {
      final run = await state.svc.start(args);
      _joinRun = run;
      _attach(run, state);
      final code = await run.exitCode;
      state.log(code == 0 ? LogLevel.success : LogLevel.warn, 'Session join terminée (exit $code).');
    } catch (e) {
      state.log(LogLevel.error, 'join : $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    final run = _joinRun;
    if (run == null) return;
    final state = AppStateScope.of(context);
    await state.svc.stop(run);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Collaboration', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
        const Text('Toute l’équipe itère sur LE même appareil — logs, hot reload et fichiers partagés.', style: TextStyle(color: Color(0xFF7A849E))),
        const SizedBox(height: 16),
        Panel(
          icon: Icons.campaign_outlined,
          title: 'Host — partager un appareil',
          trailing: _hostRun?.isRunning == true
              ? TextButton.icon(onPressed: _stopHost, icon: const Icon(Icons.stop_circle_outlined), label: const Text('Fermer la session'))
              : FilledButton.icon(onPressed: _busy ? null : _startHost, icon: const Icon(Icons.play_arrow), label: const Text('Démarrer la session (hôte)')),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_hostRun?.isRunning == true ? 'Session en cours…' : 'Démarre le serveur d’équipe LAN et affiche le point d’accès pour les coéquipiers.', style: const TextStyle(color: Color(0xFF5A6480))),
            if (_hostEndpoint != null) ...[
              const SizedBox(height: 10),
              _CopyRow(label: 'Adresse', value: _hostEndpoint!),
              const SizedBox(height: 6),
              _CopyRow(label: 'Token', value: _hostToken ?? ''),
              const SizedBox(height: 8),
              const Text('Transmettez adresse + token ; les coéquipiers se connectent via « Join » → ou en terminal : fluttergo join <adresse> --token <token>', style: TextStyle(fontSize: 12, color: Color(0xFF7A849E))),
            ],
          ]),
        ),
        const SizedBox(height: 14),
        Panel(
          icon: Icons.login,
          title: 'Join — rejoindre une session',
          trailing: _joinRun?.isRunning == true
              ? TextButton.icon(onPressed: _leave, icon: const Icon(Icons.logout), label: const Text('Se déconnecter'))
              : FilledButton.icon(onPressed: _busy ? null : _join, icon: const Icon(Icons.link), label: const Text('Se connecter')),
          child: Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SizedBox(width: 150, child: TextField(controller: _ip, decoration: const InputDecoration(labelText: 'IP de l’hôte'))),
            SizedBox(width: 90, child: TextField(controller: _port, decoration: const InputDecoration(labelText: 'Port'), keyboardType: TextInputType.number)),
            SizedBox(width: 210, child: TextField(controller: _token, decoration: const InputDecoration(labelText: 'Jeton'))),
            FilterChip(
              label: const Text('--watch (push auto de lib/)'),
              selected: _watch,
              onSelected: (v) => setState(() => _watch = v),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        if (_lines.isNotEmpty) LogView(entries: _lines, maxLines: 250),
      ]),
    );
  }
}

class _CopyRow extends StatelessWidget {
  const _CopyRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: const Color(0xFFF0F2F8), borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        SizedBox(width: 70, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800, color: Brand.navy))),
        Expanded(child: SelectableText(value, style: const TextStyle(fontFamily: 'Consolas'))),
        IconButton(
          tooltip: 'Copier',
          icon: const Icon(Icons.copy, size: 18),
          onPressed: () => Clipboard.setData(ClipboardData(text: value)),
        ),
      ]),
    );
  }
}
