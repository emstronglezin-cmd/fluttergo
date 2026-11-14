import 'package:flutter/material.dart';

import 'brand.dart';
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
import 'run_controller.dart';
import 'state_scope.dart';

export 'state_scope.dart';

/// Ordre imposé par la mission (§2) — 10 entrées latérales.
const _kDestinations = <(IconData, IconData, String)>[
  (Icons.dashboard_outlined, Icons.dashboard, 'Tableau de bord'),
  (Icons.monitor_heart_outlined, Icons.monitor_heart, 'Diagnostic'),
  (Icons.devices_other_outlined, Icons.devices_other, 'Appareils'),
  (Icons.folder_open_outlined, Icons.folder, 'Projet Flutter'),
  (Icons.usb_outlined, Icons.usb, 'Connexion USB'),
  (Icons.wifi_outlined, Icons.wifi, 'Connexion sans fil'),
  (Icons.share_outlined, Icons.share, 'Partage APK'),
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
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      DashboardScreen(onOpenScreen: (i) => setState(() => _index = i)),
      const DiagnosticScreen(),
      DevicesScreen(onOpenUsb: () => setState(() => _index = 4), onOpenWireless: () => setState(() => _index = 5)),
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
            extended: MediaQuery.of(context).size.width >= 1180,
            minExtendedWidth: 220,
            backgroundColor: Brand.navy,
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Column(children: [
                Container(
                  width: 46, height: 46,
                  decoration: BoxDecoration(color: Brand.amber, borderRadius: BorderRadius.circular(12)),
                  alignment: Alignment.center,
                  child: const Text('FG', style: TextStyle(color: Brand.navy, fontWeight: FontWeight.w900, fontSize: 19)),
                ),
                const SizedBox(height: 6),
                const Text('FLUTTER GO', style: TextStyle(color: Colors.white, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w800)),
                const Text('DESKTOP', style: TextStyle(color: Color(0xFFA8B4D0), fontSize: 9, letterSpacing: 3)),
              ]),
            ),
            destinations: [
              for (final (outlined, filled, label) in _kDestinations)
                NavigationRailDestination(icon: Icon(outlined, color: const Color(0xFFA8B4D0)), selectedIcon: Icon(filled, color: Colors.white), label: Text(label, style: const TextStyle(color: Colors.white))),
            ],
          ),
        ),
        Expanded(child: ColoredBox(color: Brand.paper, child: screens[_index])),
      ]),
      bottomNavigationBar: _SessionBar(),
    );
  }
}

/// Barre de session globale — visible dès qu’un `fluttergo run` est actif,
/// sur tous les écrans (§7 : contrôles toujours accessibles).
class _SessionBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final rc = state.runController;
    if (!rc.isRunning && rc.status != RunStatus.stopping) return const SizedBox.shrink();

    final (color, label) = switch (rc.status) {
      RunStatus.starting => (Brand.amber, 'Démarrage…'),
      RunStatus.running => (Brand.ok, 'Application en cours'),
      RunStatus.stopping => (Brand.amber, 'Arrêt…'),
      _ => (Brand.amber, 'Session'),
    };
    return Material(
      color: Brand.navy,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${rc.projectName ?? 'Projet'} — $label',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              onPressed: rc.hotReload,
              icon: const Icon(Icons.bolt, color: Brand.amber),
              label: const Text('Hot Reload', style: TextStyle(color: Colors.white)),
            ),
            TextButton.icon(
              onPressed: rc.hotRestart,
              icon: const Icon(Icons.restart_alt, color: Brand.amber),
              label: const Text('Hot Restart', style: TextStyle(color: Colors.white)),
            ),
            TextButton.icon(
              onPressed: rc.stop,
              icon: const Icon(Icons.stop_circle_outlined, color: Color(0xFFFF9B9B)),
              label: const Text('Arrêter', style: TextStyle(color: Color(0xFFFF9B9B))),
            ),
          ]),
        ),
      ),
    );
  }
}
