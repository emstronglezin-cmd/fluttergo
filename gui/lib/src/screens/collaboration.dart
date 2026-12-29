import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../errors.dart';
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

  /// Etat de la session, affiche en clair (jamais deduit de la seule presence
  /// d'un processus : on suit le demarrage et la sortie du CLI).
  String _hostStatus = 'inactive';
  String _joinStatus = 'inactive';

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
    setState(() {
      _busy = true;
      _hostStatus = 'starting';
    });
    state.log(LogLevel.command, 'fluttergo host  (${path ?? 'dossier courant'})');
    try {
      final run = await state.svc.start(['host', '--all'], workingDirectory: path);
      _hostRun = run;
      if (mounted) setState(() => _hostStatus = 'running');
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
      if (mounted) setState(() => _hostStatus = 'closed');
      state.log(code == 0 ? LogLevel.success : LogLevel.warn, 'Session hôte terminée (exit $code).');
    } catch (e) {
      if (mounted) setState(() => _hostStatus = 'failed');
      state.log(LogLevel.error, humanizeError(e, context: 'Session hôte'));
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
    setState(() {
      _busy = true;
      _joinStatus = 'connecting';
    });
    state.log(LogLevel.command, 'fluttergo ${args.join(' ')}');
    try {
      final run = await state.svc.start(args);
      _joinRun = run;
      _attach(run, state);
      if (mounted) setState(() => _joinStatus = 'joined');
      final code = await run.exitCode;
      if (mounted) setState(() => _joinStatus = 'left');
      state.log(code == 0 ? LogLevel.success : LogLevel.warn, 'Session join terminée (exit $code).');
    } catch (e) {
      if (mounted) setState(() => _joinStatus = 'failed');
      state.log(LogLevel.error, humanizeError(e, context: 'Connexion à la session'));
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
        const ScreenHeader(
          title: 'Collaboration',
          subtitle: 'Toute l’équipe itère sur le même appareil : journaux partagés, '
              'Hot Reload et fichiers synchronisés.',
        ),
        Panel(
          icon: Icons.campaign_outlined,
          title: 'Host — partager un appareil',
          trailing: _hostRun?.isRunning == true
              ? TextButton.icon(onPressed: _stopHost, icon: const Icon(Icons.stop_circle_outlined), label: const Text('Fermer la session'))
              : FilledButton.icon(onPressed: _busy ? null : _startHost, icon: const Icon(Icons.play_arrow), label: const Text('Démarrer la session (hôte)')),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _SessionStatus(
              status: _hostStatus,
              runningText: 'Session ouverte : les coéquipiers peuvent se connecter.',
              idleText: 'Démarre le serveur d’équipe sur le réseau local et publie '
                  'l’adresse à transmettre.',
            ),
            if (_hostEndpoint != null) ...[
              const SizedBox(height: 10),
              InfoRow(label: 'Adresse', value: _hostEndpoint!, mono: true, copyable: true),
              InfoRow(label: 'Jeton', value: _hostToken ?? '—', mono: true, copyable: true),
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _SessionStatus(
              status: _joinStatus,
              runningText: 'Connecté à la session de l’hôte.',
              idleText: 'Renseignez l’adresse et le jeton affichés par l’hôte.',
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SizedBox(width: 150, child: TextField(controller: _ip, decoration: const InputDecoration(labelText: 'IP de l’hôte'))),
            SizedBox(width: 90, child: TextField(controller: _port, decoration: const InputDecoration(labelText: 'Port'), keyboardType: TextInputType.number)),
            SizedBox(width: 210, child: TextField(controller: _token, decoration: const InputDecoration(labelText: 'Jeton'))),
            FilterChip(
              label: const Text('--watch (push auto de lib/)'),
              selected: _watch,
              onSelected: (v) => setState(() => _watch = v),
            ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        if (_lines.isNotEmpty) LogView(entries: _lines, maxLines: 250),
      ]),
    );
  }
}

/// Ligne d'état de session : pastille + phrase (état réel, pas une icône seule).
class _SessionStatus extends StatelessWidget {
  const _SessionStatus({
    required this.status,
    required this.runningText,
    required this.idleText,
  });

  final String status;
  final String runningText;
  final String idleText;

  @override
  Widget build(BuildContext context) {
    final (color, text) = switch (status) {
      'running' || 'joined' => (Brand.ok, runningText),
      'starting' || 'connecting' => (Brand.amber, 'Connexion en cours…'),
      'closed' || 'left' => (Brand.inkSoft, 'Session terminée.'),
      'failed' => (Brand.bad, 'La session n’a pas pu démarrer : voir la console.'),
      _ => (Brand.inkFaint, idleText),
    };
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Text(text,
            style: const TextStyle(fontSize: 12.5, color: Brand.inkSoft, height: 1.4)),
      ),
    ]);
  }
}
