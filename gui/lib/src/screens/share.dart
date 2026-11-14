import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../state_scope.dart';
import '../widgets.dart';

enum ShareStatus { idle, building, serving, failed }

/// Partage APK : compile l’APK debug via le CLI, démarre son serveur HTTP
/// local et affiche un QR code contenant la vraie URL de téléchargement.
class ShareScreen extends StatefulWidget {
  const ShareScreen({super.key});

  @override
  State<ShareScreen> createState() => _ShareScreenState();
}

class _ShareScreenState extends State<ShareScreen> {
  CliRun? _run;
  final List<LogEntry> _lines = [];
  String? _url;
  ShareStatus _status = ShareStatus.idle;
  bool _noBuild = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill from the selected project if any.
  }

  Future<void> _start() async {
    final state = AppStateScope.of(context);
    var path = state.runController.projectPath;
    if (path == null) {
      final dir = await getDirectoryPath(confirmButtonText: 'Choisir ce projet');
      if (dir == null) return;
      state.runController.selectProject(dir, null, true, null);
      path = dir;
    }

    setState(() {
      _status = ShareStatus.building;
      _lines.clear();
      _url = null;
    });
    state.log(LogLevel.command, 'fluttergo share${_noBuild ? ' --no-build' : ''}  ($path)');

    try {
      final run = await state.svc.start(['share', if (_noBuild) '--no-build'], workingDirectory: path);
      _run = run;
      run.lines.listen((line) {
        final urlMatch = RegExp(r'^URL:\s*(\S+)').firstMatch(line);
        if (urlMatch != null) {
          setState(() {
            _url = urlMatch.group(1);
            _status = ShareStatus.serving;
          });
          state.log(LogLevel.success, 'URL de partage : $_url');
        }
        setState(() => _lines.add(LogEntry(LogLevel.info, line)));
        state.log(LogLevel.info, line);
      });
      final code = await run.exitCode;
      setState(() => _status = code == 0 ? ShareStatus.idle : ShareStatus.failed);
      state.log(code == 0 ? LogLevel.success : LogLevel.warn, 'Serveur de partage arrêté (exit $code).');
    } catch (e) {
      setState(() => _status = ShareStatus.failed);
      state.log(LogLevel.error, 'share : $e');
    }
  }

  Future<void> _stop() async {
    final state = AppStateScope.of(context);
    final run = _run;
    if (run == null) return;
    state.svc.writeLine(run, 'q'); // the CLI stops sharing on "q"
    try {
      await run.exitCode.timeout(const Duration(seconds: 6));
    } catch (_) {
      await state.svc.stop(run);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final path = state.runController.projectPath;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Partager l’application', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Brand.navy)),
        const Text('Le téléphone scanne le QR code, télécharge l’APK de debug, installe — rien d’autre à installer.', style: TextStyle(color: Color(0xFF7A849E))),
        const SizedBox(height: 16),
        Panel(
          icon: Icons.qr_code_2,
          title: 'Projet & cible',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Row('Projet', path ?? '(non sélectionné — choisissez-en un)'),
            const _Row('Cible', 'Android (APK debug)'),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _noBuild,
              onChanged: _status == ShareStatus.building || _status == ShareStatus.serving ? null : (v) => setState(() => _noBuild = v),
              title: const Text('Réutiliser le dernier APK compilé (--no-build)', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          FilledButton.icon(
            onPressed: (_status == ShareStatus.building || _status == ShareStatus.serving) ? null : _start,
            icon: const Icon(Icons.build),
            label: const Text('Générer l’APK et démarrer le partage'),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: (_status == ShareStatus.serving) ? _stop : null,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Arrêter le serveur'),
          ),
          const SizedBox(width: 14),
          Text(switch (_status) {
            ShareStatus.idle => 'Serveur arrêté',
            ShareStatus.building => 'Compilation / démarrage…',
            ShareStatus.serving => '● Serveur actif',
            ShareStatus.failed => 'Échec — voir la console',
          }, style: TextStyle(fontWeight: FontWeight.w800, color: _status == ShareStatus.serving ? const Color(0xFF1E9E57) : Brand.ink)),
        ]),
        const SizedBox(height: 12),
        if (_url != null)
          Panel(
            icon: Icons.wifi_tethering,
            title: 'Scanner pour installer',
            child: Wrap(spacing: 26, runSpacing: 16, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFE2E7F2))),
                child: QrImageView(data: _url!, size: 210),
              ),
              SizedBox(
                width: 340,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Lien direct', style: TextStyle(fontWeight: FontWeight.w800, color: Brand.navy)),
                  const SizedBox(height: 4),
                  SelectableText(_url!, style: const TextStyle(fontFamily: 'Consolas')),
                  const SizedBox(height: 12),
                  const Text('Prérequis : même réseau Wi-Fi, « Sources inconnues » autorisées pour installer, '
                      'pare-feu Windows autorisant l’accès réseau privé.', style: TextStyle(fontSize: 12.5, color: Color(0xFF7A849E))),
                  const SizedBox(height: 6),
                  const Text('Nombre de téléchargements : non exposé par le CLI — aucun compteur n’est émis.', style: TextStyle(fontSize: 12, color: Color(0xFF9AA3BD))),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 12),
        if (_lines.isNotEmpty) LogView(entries: _lines, maxLines: 200),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 70, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF7A849E)))),
          Expanded(child: SelectableText(value)),
        ]),
      );
}
