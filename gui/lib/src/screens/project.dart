import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_selector/file_selector.dart';

import '../brand.dart';
import '../cli/cli_service.dart';
import '../run_controller.dart';
import '../state_scope.dart';
import '../widgets.dart';

/// Projet Flutter : sélectionner un dossier, vérifier que c'en est un,
/// récupérer les dépendances, cibler un appareil — puis lancer.
class ProjectScreen extends StatefulWidget {
  const ProjectScreen({super.key});

  @override
  State<ProjectScreen> createState() => _ProjectScreenState();
}

class _ProjectScreenState extends State<ProjectScreen> {
  bool _pubGetRunning = false;

  Future<void> _pickFolder() async {
    final dir = await getDirectoryPath(confirmButtonText: 'Choisir ce projet');
    if (dir == null || !mounted) return;
    final state = AppStateScope.of(context);
    final pubspec = File('$dir${Platform.pathSeparator}pubspec.yaml');
    final libDir = Directory('$dir${Platform.pathSeparator}lib');

    String? name;
    try {
      final pub = await pubspec.readAsString();
      final m = RegExp(r'^name:\s*(\S+)', multiLine: true).firstMatch(pub);
      name = m?.group(1);
    } catch (_) {/* handled below */}

    final errors = <String>[];
    if (!pubspec.existsSync()) errors.add('pubspec.yaml introuvable');
    if (!libDir.existsSync()) errors.add('dossier lib/ introuvable');

    final valid = errors.isEmpty;
    state.runController.selectProject(
      dir,
      name,
      valid,
      valid ? null : 'Projet Flutter invalide : ${errors.join(' ; ')}.',
    );
    state.log(valid ? LogLevel.success : LogLevel.warn,
        'Projet sélectionné : $dir ${valid ? '(valide)' : '(invalide)'}');
    if (valid && state.devices.isEmpty) state.refreshDevices();
  }

  Future<void> _pubGet() async {
    final state = AppStateScope.of(context);
    final path = state.runController.projectPath;
    if (path == null) return;
    setState(() => _pubGetRunning = true);
    state.log(LogLevel.command, 'flutter pub get  ($path)');
    try {
      final res = await Process.run('flutter', ['pub', 'get'],
          workingDirectory: path, stdoutEncoding: utf8, stderrEncoding: utf8);
      for (final line in (res.stdout as String).split('\n')) {
        if (line.trim().isNotEmpty) state.log(LogLevel.info, line);
      }
      state.log(res.exitCode == 0 ? LogLevel.success : LogLevel.error,
          'flutter pub get → exit ${res.exitCode}');
    } catch (e) {
      state.log(LogLevel.error, 'flutter pub get : $e');
    } finally {
      if (mounted) setState(() => _pubGetRunning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final rc = state.runController;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const ScreenHeader(
          title: 'Projet Flutter',
          subtitle: 'Sélectionnez un dossier existant : il est vérifié, puis tout se pilote '
              'depuis cet écran.',
        ),
        Panel(
          icon: Icons.folder_open,
          title: 'Dossier du projet',
          trailing: FilledButton.icon(onPressed: _pickFolder, icon: const Icon(Icons.folder), label: const Text('Sélectionner…')),
          child: rc.projectPath == null
              ? const Text('Aucun projet sélectionné.', style: TextStyle(color: Color(0xFF7A849E)))
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _Row(label: 'Nom', value: rc.projectName ?? '(indéterminé)'),
                  _Row(label: 'Chemin', value: rc.projectPath!),
                  const SizedBox(height: 8),
                  if (rc.projectValid)
                    const Row(children: [Icon(Icons.check_circle, color: Brand.ok, size: 20), SizedBox(width: 8), Text('Projet Flutter valide (pubspec.yaml + lib/ présents).', style: TextStyle(color: Color(0xFF1E9E57), fontWeight: FontWeight.w600))])
                  else
                    Row(children: [const Icon(Icons.error_outline, color: Brand.bad, size: 20), const SizedBox(width: 8), Expanded(child: Text(rc.projectError ?? 'Projet invalide', style: const TextStyle(color: Brand.bad)))]),
                ]),
        ),
        const SizedBox(height: 14),
        if (rc.projectValid) ...[
          Panel(
            icon: Icons.extension,
            title: 'Dépendances',
            trailing: OutlinedButton.icon(
              onPressed: _pubGetRunning ? null : _pubGet,
              icon: _pubGetRunning ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download),
              label: Text(_pubGetRunning ? 'En cours…' : 'flutter pub get'),
            ),
            child: const Text('Recharge les packages du projet (équivalent terminal de « flutter pub get »).'),
          ),
          const SizedBox(height: 14),
          Panel(
            icon: Icons.devices_other,
            title: 'Cible d’exécution',
            trailing: TextButton.icon(onPressed: state.refreshDevices, icon: const Icon(Icons.refresh, size: 18), label: const Text('Actualiser')),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: rc.selectAllDevices,
                onChanged: (v) => setState(() => rc.selectAllDevices = v),
                title: const Text('Tous les appareils détectés (--all)', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
              if (!rc.selectAllDevices)
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final d in state.devices)
                    FilterChip(
                      label: Text('${d.name} [${d.id}]'),
                      selected: rc.selectedDeviceIds.contains(d.id),
                      onSelected: (sel) => setState(() {
                        sel ? rc.selectedDeviceIds.add(d.id) : rc.selectedDeviceIds.remove(d.id);
                      }),
                    ),
                  if (state.devices.isEmpty) const Text('Aucun appareil — actualisez.'),
                ]),
            ]),
          ),
          const SizedBox(height: 14),
          _LaunchBar(controller: rc),
        ],
        if (rc.status != RunStatus.idle || rc.lines.isNotEmpty) ...[
          const SizedBox(height: 14),
          _SessionPanel(controller: rc),
        ],
      ]),
    );
  }
}

/// Session en cours : contrôles toujours accessibles + logs en direct.
class _SessionPanel extends StatelessWidget {
  const _SessionPanel({required this.controller});

  final RunController controller;

  @override
  Widget build(BuildContext context) {
    final rc = controller;
    final running = rc.isRunning;
    return Panel(
      icon: Icons.bolt,
      title: 'Session — Hot Reload / Hot Restart / Logs',
      trailing: IconButton(tooltip: 'Effacer les logs', onPressed: rc.clearLines, icon: const Icon(Icons.cleaning_services_outlined)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton.icon(
            onPressed: running ? rc.hotReload : null,
            icon: const Icon(Icons.bolt),
            label: const Text('Hot Reload'),
          ),
          FilledButton.icon(
            onPressed: running ? rc.hotRestart : null,
            style: FilledButton.styleFrom(backgroundColor: Brand.navySoft),
            icon: const Icon(Icons.restart_alt),
            label: const Text('Hot Restart'),
          ),
          OutlinedButton.icon(
            onPressed: running ? rc.stop : null,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Arrêter'),
          ),
          const Chip(avatar: Icon(Icons.keyboard, size: 16), label: Text('Raccourcis CLI : r / R / q')),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 280,
          child: rc.lines.isEmpty
              ? const Center(child: Text('En attente de sortie…', style: TextStyle(color: Color(0xFF9AA3BD))))
              : LogView(entries: rc.lines, maxLines: 500),
        ),
      ]),
    );
  }
}

class _LaunchBar extends StatelessWidget {
  const _LaunchBar({required this.controller});
  final RunController controller;

  @override
  Widget build(BuildContext context) {
    return Panel(
      icon: Icons.rocket_launch,
      title: 'Lancer l’application',
      child: Row(children: [
        FilledButton.icon(
          onPressed: controller.isRunning ? null : controller.start,
          icon: const Icon(Icons.play_arrow),
          label: const Text('Démarrer sur la cible'),
        ),
        const SizedBox(width: 10),
        OutlinedButton.icon(
          onPressed: controller.isRunning ? controller.stop : null,
          icon: const Icon(Icons.stop),
          label: const Text('Arrêter'),
        ),
        const SizedBox(width: 10),
        Text(switch (controller.status) {
          RunStatus.idle => 'En attente',
          RunStatus.preparing => 'Préparation…',
          RunStatus.building => 'Compilation…',
          RunStatus.starting => 'Démarrage…',
          RunStatus.running => 'En cours d’exécution',
          RunStatus.stopping => 'Arrêt…',
          RunStatus.exited => 'Terminé (exit ${controller.lastExitCode})',
          RunStatus.failed => 'Échec (exit ${controller.lastExitCode})',
        }, style: const TextStyle(fontWeight: FontWeight.w700, color: Brand.navy)),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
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
