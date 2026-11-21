import 'package:flutter/material.dart';

import 'brand.dart';
import 'cli/cli_models.dart';
import 'dev_harness.dart';
import 'run_controller.dart';
import 'screens/collaboration.dart';
import 'screens/console.dart';
import 'screens/dashboard.dart';
import 'screens/devices.dart';
import 'screens/diagnostic.dart';
import 'screens/project.dart';
import 'screens/settings.dart';
import 'screens/share.dart';
import 'screens/usb_connect.dart';
import 'screens/wireless_connect.dart';
import 'state_scope.dart';
import 'widgets.dart';

export 'state_scope.dart';

/// Les dix écrans du produit, dans l'ordre du parcours utilisateur :
/// comprendre son environnement, brancher un appareil, lancer, partager.
const _kDestinations = <(IconData, IconData, String)>[
  (Icons.dashboard_outlined, Icons.dashboard, 'Tableau de bord'),
  (Icons.monitor_heart_outlined, Icons.monitor_heart, 'Diagnostic'),
  (Icons.devices_other_outlined, Icons.devices_other, 'Appareils'),
  (Icons.folder_outlined, Icons.folder, 'Projet Flutter'),
  (Icons.usb_outlined, Icons.usb, 'Connexion USB'),
  (Icons.wifi_outlined, Icons.wifi, 'Connexion sans fil'),
  (Icons.qr_code_2_outlined, Icons.qr_code_2, 'Partage APK'),
  (Icons.groups_outlined, Icons.groups, 'Collaboration'),
  (Icons.terminal_outlined, Icons.terminal, 'Console'),
  (Icons.settings_outlined, Icons.settings, 'Paramètres'),
];

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = kInitialScreen;

  void _open(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final wide = MediaQuery.of(context).size.width >= 1180;

    final screens = <Widget>[
      DashboardScreen(onOpenScreen: _open),
      const DiagnosticScreen(),
      DevicesScreen(onOpenUsb: () => _open(4), onOpenWireless: () => _open(5)),
      const ProjectScreen(),
      const UsbConnectScreen(),
      const WirelessConnectScreen(),
      const ShareScreen(),
      const CollaborationScreen(),
      const ConsoleScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SafeArea(
          child: NavigationRail(
            extended: wide,
            minExtendedWidth: 232,
            selectedIndex: _index,
            onDestinationSelected: _open,
            leading: _RailHeader(extended: wide),
            trailing: const Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    _RailStatus(),
                    SizedBox(height: 10),
                    Text(
                      'v${Brand.appVersion}',
                      style: TextStyle(color: Color(0xFF6B7AA0), fontSize: 10.5),
                    ),
                  ]),
                ),
              ),
            ),
            destinations: [
              for (final (outlined, filled, label) in _kDestinations)
                NavigationRailDestination(
                  icon: Icon(outlined),
                  selectedIcon: Icon(filled),
                  label: Text(label),
                ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: Brand.paper,
            child: Column(children: [
              _ContextBar(onOpenScreen: _open),
              Expanded(child: screens[_index]),
            ]),
          ),
        ),
      ]),
      bottomNavigationBar: state.runController.isRunning || state.runController.status == RunStatus.stopping
          ? const SessionBar()
          : null,
    );
  }
}

/// En-tête du rail : marque + nom produit.
class _RailHeader extends StatelessWidget {
  const _RailHeader({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(extended ? 16 : 0, 18, extended ? 12 : 0, 18),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/brand/fluttergo_mark.png',
            width: 40,
            height: 40,
            filterQuality: FilterQuality.high,
            semanticLabel: 'Flutter Go',
          ),
          if (extended) ...[
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('FLUTTER GO',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12.5,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w800,
                    )),
                Text('DESKTOP',
                    style: TextStyle(
                      color: Brand.railText,
                      fontSize: 9.5,
                      letterSpacing: 2.6,
                    )),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// État du CLI rappelé en bas du rail, toujours visible.
class _RailStatus extends StatelessWidget {
  const _RailStatus();

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final ready = state.cliReady == true;
    final color = ready ? Brand.ok : (state.cliReady == null ? Brand.amber : Brand.bad);
    final label = ready ? 'CLI prêt' : (state.cliReady == null ? 'Détection…' : 'CLI absent');
    return Tooltip(
      message: ready ? state.cliPath : 'Ouvrez « Paramètres » pour indiquer le chemin du CLI',
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(label, style: const TextStyle(color: Brand.railText, fontSize: 10.5)),
      ]),
    );
  }
}

/// Bandeau permanent : état du diagnostic, des appareils et de la session.
/// Il répond à la question « où j'en suis ? » depuis n'importe quel écran.
class _ContextBar extends StatelessWidget {
  const _ContextBar({required this.onOpenScreen});

  final void Function(int index) onOpenScreen;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final report = state.doctor;
    final ready = state.usableDevices.length;

    final doctorTone = report == null
        ? Brand.inkFaint
        : (report.ok ? Brand.ok : (report.failures > 0 ? Brand.bad : Brand.warn));
    final doctorLabel = report == null
        ? 'Diagnostic non lancé'
        : (report.ok
            ? 'Environnement opérationnel'
            : '${report.failures} échec(s) · ${report.warnings} alerte(s)');

    final deviceTone = state.devices.isEmpty ? Brand.inkFaint : Brand.ok;

    return LayoutBuilder(builder: (context, constraints) {
      // Fenêtre étroite : libellés raccourcis, action Console en icône seule.
      final compact = constraints.maxWidth < 1120;
      return Container(
        height: 52,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Brand.line)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        child: Row(children: [
          _ContextChip(
            icon: Icons.monitor_heart_outlined,
            tone: doctorTone,
            label: compact ? _shortDoctor(state.doctor) : doctorLabel,
            busy: state.doctorRunning,
            onTap: () => onOpenScreen(1),
          ),
          const SizedBox(width: 10),
          _ContextChip(
            icon: Icons.devices_other_outlined,
            tone: deviceTone,
            label: compact ? '$ready appareil(s)' : (ready == 0 ? 'Aucun appareil prêt' : '$ready appareil(s) prêt(s)'),
            busy: state.devicesLoading,
            onTap: () => onOpenScreen(2),
          ),
          if (state.unauthorizedCount > 0) ...[
            const SizedBox(width: 10),
            _ContextChip(
              icon: Icons.lock_outline,
              tone: Brand.warn,
              label: '${state.unauthorizedCount} à autoriser',
              onTap: () => onOpenScreen(2),
            ),
          ],
          const Spacer(),
          if (!compact && state.runController.projectName != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.folder_outlined, size: 15, color: Brand.inkSoft),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text(state.runController.projectName!,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Brand.inkSoft)),
                ),
              ]),
            ),
          if (compact)
            IconButton(
              tooltip: 'Console',
              onPressed: () => onOpenScreen(8),
              icon: const Icon(Icons.terminal_outlined, size: 19),
            )
          else
            TextButton.icon(
              onPressed: () => onOpenScreen(8),
              icon: const Icon(Icons.terminal_outlined, size: 16),
              label: const Text('Console'),
            ),
        ]),
      );
    });
  }

  static String _shortDoctor(DoctorReport? report) {
    if (report == null) return 'Non mesuré';
    if (report.ok) return 'Opérationnel';
    return '${report.failures} échec(s)';
  }
}

class _ContextChip extends StatelessWidget {
  const _ContextChip({
    required this.icon,
    required this.tone,
    required this.label,
    required this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final Color tone;
  final String label;
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Brand.paper,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Brand.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (busy)
            InlineSpinner(size: 12, color: tone)
          else
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            ),
          const SizedBox(width: 7),
          Icon(icon, size: 14, color: Brand.inkSoft),
          const SizedBox(width: 5),
          Text(label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Brand.ink)),
        ]),
      ),
    );
  }
}

/// Barre de session globale : visible dès qu'une exécution est en cours,
/// quel que soit l'écran. Hot Reload / Hot Restart / Arrêt toujours à portée.
class SessionBar extends StatelessWidget {
  const SessionBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final controller = state.runController;
    if (!controller.isRunning && controller.status != RunStatus.stopping) {
      return const SizedBox.shrink();
    }

    final (color, label) = switch (controller.status) {
      RunStatus.preparing => (Brand.amber, controller.phase),
      RunStatus.building => (Brand.amber, controller.phase),
      RunStatus.starting => (Brand.amber, 'Démarrage'),
      RunStatus.running => (Brand.ok, controller.phase.isEmpty ? 'En cours' : controller.phase),
      RunStatus.stopping => (Brand.amber, 'Arrêt en cours'),
      _ => (Brand.amber, 'Session'),
    };

    return Material(
      color: Brand.navyDeep,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Row(children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${controller.projectName ?? 'Projet'} — $label',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              onPressed: controller.isRunning ? controller.hotReload : null,
              icon: const Icon(Icons.bolt, color: Brand.amber, size: 18),
              label: const Text('Hot Reload', style: TextStyle(color: Colors.white)),
            ),
            TextButton.icon(
              onPressed: controller.isRunning ? controller.hotRestart : null,
              icon: const Icon(Icons.restart_alt, color: Brand.amber, size: 18),
              label: const Text('Hot Restart', style: TextStyle(color: Colors.white)),
            ),
            TextButton.icon(
              onPressed: controller.stop,
              icon: const Icon(Icons.stop_circle_outlined, color: Color(0xFFFF9B9B), size: 18),
              label: const Text('Arrêter', style: TextStyle(color: Color(0xFFFF9B9B))),
            ),
          ]),
        ),
      ),
    );
  }
}
