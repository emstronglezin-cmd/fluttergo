import 'package:flutter/material.dart';

import '../brand.dart';
import '../cli/cli_models.dart';
import '../state.dart';
import '../state_scope.dart';
import '../widgets.dart';
import 'attach.dart';

/// Appareils : ce qu'adb confirme, comment il est relié, et quoi faire si un
/// appareil est visible mais inutilisable.
///
/// La liste se rafraîchit toute seule tant que l'écran est ouvert : brancher
/// ou débrancher un câble se voit sans cliquer. Aucun appareil n'est affiché
/// comme « prêt » sans que adb ne le confirme (`state == device`).
class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key, required this.onOpenUsb, required this.onOpenWireless});

  final VoidCallback onOpenUsb;
  final VoidCallback onOpenWireless;

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  /// Référence conservée hors du contexte : `dispose()` ne peut pas interroger
  /// l'arbre de widgets (l'élément n'est déjà plus stable à ce moment).
  AppState? _state;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state = AppStateScope.of(context);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _state
        ?..refreshDevices()
        ..setDevicePolling(true);
    });
  }

  @override
  void dispose() {
    // Le sondage s'arrête en quittant l'écran : aucun appel réseau inutile.
    _state?.setDevicePolling(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final devices = state.devices;
    final ready = devices.where((d) => d.usable).toList();
    final problems = devices.where((d) => !d.usable).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        ScreenHeader(
          title: 'Appareils',
          subtitle: state.devicesCheckedAt == null
              ? 'Aucune détection effectuée pour l’instant.'
              : 'Actualisation automatique toutes les '
                  '${AppState.devicePollInterval.inSeconds} s · dernière mesure à '
                  '${_hhmm(state.devicesCheckedAt!)}',
          actions: [
            OutlinedButton.icon(
              onPressed: state.devicesLoading ? null : () => state.refreshDevices(),
              icon: state.devicesLoading
                  ? const InlineSpinner(size: 14, color: Brand.navy)
                  : const Icon(Icons.refresh),
              label: Text(state.devicesLoading ? 'Détection…' : 'Actualiser'),
            ),
            FilledButton.icon(
              onPressed: widget.onOpenUsb,
              icon: const Icon(Icons.usb),
              label: const Text('Connecter par USB'),
            ),
          ],
        ),

        if (state.unauthorizedCount > 0) ...[
          const Callout(
            tone: CalloutTone.warning,
            title: 'Autorisation en attente sur le téléphone',
            message: 'Déverrouillez le téléphone : une fenêtre « Autoriser le débogage USB ? » '
                'est affichée. Cochez « Toujours autoriser pour cet ordinateur », puis acceptez. '
                'L’appareil basculera automatiquement en « prêt ».',
          ),
          const SizedBox(height: 14),
        ],
        if (state.offlineCount > 0) ...[
          const Callout(
            tone: CalloutTone.error,
            title: 'Appareil hors ligne',
            message: 'adb voit l’appareil mais ne lui parle plus. Débranchez puis rebranchez le '
                'câble, ou relancez le serveur adb depuis le Diagnostic (action « Redémarrer le '
                'serveur adb »).',
          ),
          const SizedBox(height: 14),
        ],

        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            flex: 3,
            child: Panel(
              icon: Icons.devices_other,
              title: 'Appareils détectés',
              subtitle: '${ready.length} prêt(s) · ${problems.length} à traiter',
              trailing: state.devicesLoading
                  ? const InlineSpinner(size: 15, color: Brand.navy)
                  : null,
              child: devices.isEmpty
                  ? EmptyState(
                      icon: Icons.phonelink_off,
                      title: 'Aucun appareil détecté',
                      message: state.devicesError ??
                          'adb ne signale aucun appareil. Branchez un téléphone avec le débogage '
                              'USB activé, connectez-le sans fil, ou lancez sur le navigateur.',
                      action: TextButton(
                        onPressed: widget.onOpenWireless,
                        child: const Text('Connexion sans fil'),
                      ),
                    )
                  : Column(children: [
                      for (final device in devices) ...[
                        _DeviceTile(device: device),
                        if (device != devices.last) const Divider(height: 18),
                      ],
                    ]),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Column(children: [
              Panel(
                icon: Icons.hub_outlined,
                title: 'Comment connecter',
                child: Column(children: [
                  _ConnectOption(
                    icon: Icons.usb,
                    title: 'Par câble USB',
                    detail: 'Le plus simple. Un câble de données, le débogage USB activé, '
                        'une autorisation à accepter.',
                    onTap: widget.onOpenUsb,
                  ),
                  const SizedBox(height: 8),
                  _ConnectOption(
                    icon: Icons.wifi,
                    title: 'Sans fil',
                    detail: 'Android 11 et plus : code d’appairage. Tous les Android : bascule '
                        'TCP/IP après un premier branchement.',
                    onTap: widget.onOpenWireless,
                  ),
                  const SizedBox(height: 8),
                  _ConnectOption(
                    icon: Icons.phone_iphone,
                    title: 'iPhone (Attach)',
                    detail: 'Se connecter à une app déjà installée. La compilation iOS exige macOS.',
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        appBar: AppBar(
                          title: const Text('iPhone / Attach'),
                          backgroundColor: Brand.navy,
                          foregroundColor: Colors.white,
                        ),
                        body: const AttachScreen(),
                      ),
                    )),
                  ),
                  const SizedBox(height: 8),
                  _ConnectOption(
                    icon: Icons.language,
                    title: 'Navigateur (Chrome / Edge)',
                    detail: 'Aucun appareil nécessaire pour une première prise en main.',
                    onTap: widget.onOpenUsb,
                  ),
                ]),
              ),
              const SizedBox(height: 16),
              const Panel(
                icon: Icons.help_outline,
                title: 'Un appareil n’apparaît pas ?',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _Hint('Le câble transmet-il des données ? Beaucoup de câbles ne font que charger.'),
                  _Hint('Le « Débogage USB » est-il activé dans les options développeur ?'),
                  _Hint('La fenêtre d’autorisation a-t-elle été acceptée sur le téléphone ?'),
                  _Hint('Le serveur adb répond-il ? Voir Diagnostic → ADB.'),
                ]),
              ),
            ]),
          ),
        ]),
      ]),
    );
  }

  static String _hhmm(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.device});

  final DeviceEntry device;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final (tone, stateLabel) = switch (device.state) {
      'device' => (Brand.ok, 'Prêt'),
      'unauthorized' => (Brand.warn, 'Non autorisé'),
      'offline' => (Brand.bad, 'Hors ligne'),
      _ => (Brand.inkSoft, device.state),
    };
    final icon = switch (device.transport) {
      DeviceTransport.usb => Icons.usb,
      DeviceTransport.wireless => Icons.wifi,
      DeviceTransport.emulator => Icons.phonelink,
      DeviceTransport.web => Icons.language,
      DeviceTransport.unknown => Icons.device_unknown,
    };

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: tone.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 19, color: tone),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Les étiquettes passent à la ligne plutôt que de déborder sur les
          // fenêtres étroites.
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(device.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w700, color: Brand.ink)),
              Tag(label: device.transportLabel, color: Brand.navy),
              Tag(label: stateLabel, color: tone),
              // Pas de doublon : le transport dit déjà « Émulateur ».
              if (device.emulator && device.transport != DeviceTransport.emulator)
                const Tag(label: 'Émulateur', color: Brand.inkSoft),
            ],
          ),
          const SizedBox(height: 3),
          Row(children: [
            SelectableText(device.id,
                style: const TextStyle(fontFamily: 'Consolas', fontSize: 11.5, color: Brand.inkSoft)),
            if (device.platform.isNotEmpty) ...[
              const SizedBox(width: 10),
              Flexible(
                child: Text(device.platform,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: Brand.inkFaint)),
              ),
            ],
          ]),
          if (!device.usable) ...[
            const SizedBox(height: 5),
            Text(
              device.state == 'unauthorized'
                  ? 'Acceptez la demande d’autorisation sur le téléphone.'
                  : 'Reconnexion nécessaire : débranchez puis rebranchez.',
              style: TextStyle(fontSize: 11.5, color: tone),
            ),
          ],
        ]),
      ),
      CopyButton(text: device.id, compact: true, label: 'Copier l’identifiant'),
      if (device.usable)
        TextButton(
          onPressed: () => state.runController.selectProject(
            state.runController.projectPath ?? '',
            state.runController.projectName,
            false,
            'Sélectionnez un projet pour lancer sur cet appareil.',
          ),
          child: const Text('Cibler'),
        ),
    ]);
  }
}

class _ConnectOption extends StatelessWidget {
  const _ConnectOption({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Brand.paper,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(children: [
            Icon(icon, size: 18, color: Brand.navy),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Brand.navy)),
                Text(detail,
                    style: const TextStyle(fontSize: 11.5, color: Brand.inkSoft, height: 1.35)),
              ]),
            ),
            const Icon(Icons.chevron_right, size: 18, color: Brand.inkFaint),
          ]),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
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
