import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../errors.dart';
import '../state_scope.dart';
import '../widgets.dart';

enum ShareStatus { idle, building, serving, failed }

/// Partage APK : compile l'APK debug via le CLI, démarre son serveur HTTP
/// local et affiche un QR code contenant l'URL réellement servie.
///
/// L'URL affichée vient du CLI (`URL: http://<ip-lan>:<port>/app.apk`) ; elle
/// n'est jamais reconstruite ici. Le test de joignabilité, lui, est une vraie
/// connexion TCP depuis ce poste : si le port ne répond pas, l'écran le dit
/// au lieu d'afficher un QR code qui ne mènerait nulle part.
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

  /// Résultat du test TCP sur l'URL de partage (null = pas encore testé).
  bool? _reachable;
  bool _checking = false;
  String _checkDetail = '';
  DateTime? _servingSince;

  @override
  void dispose() {
    // Couper le serveur si l'utilisateur quitte l'écran en cours de partage.
    final run = _run;
    if (run != null && run.isRunning) {
      run.process.stdin.writeln('q');
    }
    super.dispose();
  }

  Future<void> _start() async {
    final state = AppStateScope.of(context);
    var path = state.runController.projectPath;
    if (path == null) {
      final dir = await getDirectoryPath(confirmButtonText: 'Choisir ce projet');
      if (dir == null) return;
      final pubspec = File('$dir${Platform.pathSeparator}pubspec.yaml');
      final valid = pubspec.existsSync();
      state.runController.selectProject(dir, null, valid, valid ? null : 'pubspec.yaml introuvable');
      if (!valid) return;
      path = dir;
    }

    setState(() {
      _status = ShareStatus.building;
      _lines.clear();
      _url = null;
      _reachable = null;
      _checkDetail = '';
    });
    state.log(LogLevel.command, 'fluttergo share${_noBuild ? ' --no-build' : ''}  ($path)');

    try {
      final run = await state.svc.start(
        ['share', if (_noBuild) '--no-build'],
        workingDirectory: path,
      );
      _run = run;
      run.lines.listen((line) {
        final match = RegExp(r'^URL:\s*(\S+)').firstMatch(line);
        if (match != null) {
          setState(() {
            _url = match.group(1);
            _status = ShareStatus.serving;
            _servingSince = DateTime.now();
          });
          state.log(LogLevel.success, 'URL de partage : $_url');
          _probeServer();
        }
        if (!mounted) return;
        setState(() => _lines.add(LogEntry(LogLevel.info, line)));
        state.log(LogLevel.info, line);
      });
      final code = await run.exitCode;
      if (!mounted) return;
      setState(() {
        _status = code == 0 ? ShareStatus.idle : ShareStatus.failed;
        _reachable = null;
      });
      state.log(code == 0 ? LogLevel.success : LogLevel.warn,
          'Serveur de partage arrêté (code $code).');
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = ShareStatus.failed);
      state.log(LogLevel.error, humanizeError(e, context: 'Partage'));
    }
  }

  /// Vérifie que le serveur de partage répond réellement depuis ce poste.
  Future<void> _probeServer() async {
    final url = _url;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host.isEmpty) return;
    setState(() {
      _checking = true;
      _reachable = null;
      _checkDetail = '';
    });
    try {
      final socket = await Socket.connect(uri.host, uri.port, timeout: const Duration(seconds: 4));
      socket.destroy();
      if (!mounted) return;
      setState(() {
        _reachable = true;
        _checking = false;
        _checkDetail = 'Port ${uri.port} joignable sur ${uri.host}.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _reachable = false;
        _checking = false;
        _checkDetail = humanizeError(e, context: 'Test du serveur');
      });
    }
  }

  Future<void> _stop() async {
    final state = AppStateScope.of(context);
    final run = _run;
    if (run == null) return;
    state.svc.writeLine(run, 'q');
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
    final busy = _status == ShareStatus.building || _status == ShareStatus.serving;
    final serving = _status == ShareStatus.serving;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ScreenHeader(
          title: 'Partage APK',
          subtitle: 'Le téléphone scanne le QR code, télécharge l’APK, installe. '
              'Rien à installer sur le téléphone.',
          actions: [
            if (serving)
              OutlinedButton.icon(
                onPressed: _stop,
                icon: const Icon(Icons.stop_circle_outlined),
                label: const Text('Arrêter le serveur'),
              ),
            FilledButton.icon(
              onPressed: busy ? null : _start,
              icon: _status == ShareStatus.building
                  ? const InlineSpinner(size: 15)
                  : const Icon(Icons.build),
              label: Text(_status == ShareStatus.building
                  ? 'Compilation de l’APK…'
                  : 'Générer l’APK et partager'),
            ),
          ],
        ),

        if (path == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Callout(
              tone: CalloutTone.info,
              title: 'Aucun projet sélectionné',
              message: 'Le bouton « Générer l’APK » vous demandera de choisir un dossier '
                  'Flutter (contenant pubspec.yaml). Vous pouvez aussi le choisir à l’avance '
                  'dans « Projet Flutter ».',
            ),
          ),

        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 3,
            child: Column(children: [
              if (serving && _url != null)
                Panel(
                  icon: Icons.qr_code_2,
                  title: 'Scanner pour installer',
                  subtitle: 'Avec l’appareil photo du téléphone, sur le même réseau.',
                  child: Wrap(spacing: 26, runSpacing: 18, crossAxisAlignment: WrapCrossAlignment.start, children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Brand.line),
                      ),
                      child: QrImageView(
                        data: _url!,
                        size: 208,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Brand.navy,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Brand.navy,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 330,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Text('Lien direct',
                            style: TextStyle(fontWeight: FontWeight.w800, color: Brand.navy)),
                        const SizedBox(height: 4),
                        Row(children: [
                          Flexible(
                            child: SelectableText(_url!,
                                style: const TextStyle(fontFamily: 'Consolas', fontSize: 12.5)),
                          ),
                          CopyButton(text: _url!, compact: true),
                        ]),
                        const SizedBox(height: 12),
                        _ServerCheck(
                          checking: _checking,
                          reachable: _reachable,
                          detail: _checkDetail,
                          onRetry: _probeServer,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Si le téléphone n’ouvre pas la page : autorisez Dart/Flutter Go dans '
                          'le pare-feu Windows (réseaux privés), et vérifiez que le téléphone est '
                          'sur le même Wi-Fi — pas sur un partage de connexion mobile.',
                          style: TextStyle(fontSize: 12, color: Brand.inkSoft, height: 1.45),
                        ),
                      ]),
                    ),
                  ]),
                )
              else if (_status == ShareStatus.building)
                Panel(
                  icon: Icons.hourglass_top,
                  title: 'Compilation de l’APK en cours',
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const LinearProgressIndicator(minHeight: 3, color: Brand.amber),
                    const SizedBox(height: 12),
                    const Text(
                      'Flutter compile l’APK debug, puis Flutter Go démarre le serveur de '
                      'téléchargement. Cette étape peut durer plusieurs minutes au premier build.',
                      style: TextStyle(fontSize: 12.5, color: Brand.inkSoft, height: 1.45),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 220,
                      child: _lines.isEmpty
                          ? const Center(
                              child: Text('En attente de la sortie du CLI…',
                                  style: TextStyle(color: Brand.inkFaint)))
                          : LogView(entries: _lines, maxLines: 200),
                    ),
                  ]),
                )
              else
                Panel(
                  icon: Icons.qr_code_2,
                  title: 'Prêt à partager',
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text(
                      'Flutter Go compile l’APK de votre projet et le sert sur votre réseau local. '
                      'Le téléphone le télécharge en scannant un QR code : aucun store, aucun câble.',
                      style: TextStyle(fontSize: 13, color: Brand.ink, height: 1.5),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 180,
                      child: _lines.isEmpty
                          ? const EmptyState(
                              icon: Icons.qr_code_2,
                              title: 'En attente',
                              message: 'Cliquez sur « Générer l’APK et partager » pour démarrer.',
                            )
                          : LogView(entries: _lines, maxLines: 150),
                    ),
                  ]),
                ),
            ]),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Column(children: [
              Panel(
                icon: Icons.folder_outlined,
                title: 'Source',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  InfoRow(label: 'Projet', value: path ?? 'non sélectionné'),
                  const InfoRow(label: 'Cible', value: 'Android · APK debug'),
                  if (_servingSince != null)
                    InfoRow(label: 'Serveur', value: 'actif depuis ${_elapsed(_servingSince!)}'),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _noBuild,
                    onChanged: busy ? null : (v) => setState(() => _noBuild = v),
                    title: const Text('Réutiliser le dernier APK',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text(
                      'Évite une nouvelle compilation (--no-build).',
                      style: TextStyle(fontSize: 11.5),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              const Panel(
                icon: Icons.security,
                title: 'Ce que fait le CLI',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _Step('Compile l’APK debug du projet sélectionné.'),
                  _Step('Démarre un serveur HTTP local sur toute interface réseau.'),
                  _Step('Publie une URL avec l’adresse IP du poste (jamais localhost).'),
                  _Step('S’arrête proprement à la demande, ou en quittant cet écran.'),
                ]),
              ),
            ]),
          ),
        ]),
      ]),
    );
  }

  static String _elapsed(DateTime since) {
    final d = DateTime.now().difference(since);
    if (d.inMinutes < 1) return '${d.inSeconds} s';
    return '${d.inMinutes} min ${d.inSeconds % 60} s';
  }
}

/// Verdict du test de joignabilité du serveur de partage.
class _ServerCheck extends StatelessWidget {
  const _ServerCheck({
    required this.checking,
    required this.reachable,
    required this.detail,
    required this.onRetry,
  });

  final bool checking;
  final bool? reachable;
  final String detail;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (checking) {
      return const Row(children: [
        InlineSpinner(size: 14, color: Brand.navy),
        SizedBox(width: 9),
        Text('Vérification du serveur…', style: TextStyle(fontSize: 12.5, color: Brand.inkSoft)),
      ]);
    }
    if (reachable == null) return const SizedBox.shrink();
    return Callout(
      tone: reachable! ? CalloutTone.success : CalloutTone.warning,
      message: reachable!
          ? 'Serveur joignable depuis ce poste. ${detail.isEmpty ? '' : detail}'
          : 'Le serveur ne répond pas depuis ce poste : ${detail.isEmpty ? 'raison inconnue' : detail}',
      action: TextButton(onPressed: onRetry, child: const Text('Retester')),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Icon(Icons.circle, size: 5, color: Brand.inkFaint),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 12, color: Brand.inkSoft, height: 1.4)),
          ),
        ]),
      );
}
