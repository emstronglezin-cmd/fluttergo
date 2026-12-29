import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'brand.dart';
import 'cli/cli_models.dart';
import 'cli/cli_service.dart';

/// En-tête d'écran : titre, sous-titre, action principale à droite.
///
/// Tous les écrans l'utilisent, ce qui garantit la même hiérarchie visuelle
/// partout et un point d'ancrage unique pour les futures évolutions.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Largeur en dessous de laquelle les actions passent sous le titre.
  static const _stackBelow = 780.0;

  @override
  Widget build(BuildContext context) {
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: Brand.navy,
            letterSpacing: -0.3,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(subtitle!,
              style: const TextStyle(fontSize: 13.5, color: Brand.inkSoft, height: 1.4)),
        ],
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: LayoutBuilder(builder: (context, constraints) {
        final actionWrap = Wrap(
          spacing: 10,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.end,
          children: actions,
        );
        if (constraints.maxWidth < _stackBelow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              titleBlock,
              if (actions.isNotEmpty) ...[const SizedBox(height: 12), actionWrap],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: titleBlock),
            if (actions.isNotEmpty) ...[
              const SizedBox(width: 16),
              // Les actions ne dépassent jamais la moitié de la largeur :
              // au-delà, le Wrap interne renvoie les boutons à la ligne.
              Flexible(child: actionWrap),
            ],
          ],
        );
      }),
    );
  }
}

/// Pastille d'état : point coloré + libellé. Le sens ne repose jamais sur la
/// seule couleur (le texte dit l'état).
class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.severity, this.label});

  final CheckSeverity severity;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final (color, text) = switch (severity) {
      CheckSeverity.ok => (Brand.ok, 'OK'),
      CheckSeverity.warning => (Brand.warn, 'Attention'),
      CheckSeverity.failure => (Brand.bad, 'Échec'),
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 8),
      Text(label ?? text,
          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12.5)),
    ]);
  }
}

/// Petite étiquette d'information (état, mode, source).
class Tag extends StatelessWidget {
  const Tag({
    super.key,
    required this.label,
    this.color = Brand.navy,
    this.background,
    this.icon,
  });

  final String label;
  final Color color;
  final Color? background;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
        ],
        Text(label,
            style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Panneau blanc : en-tête (icône + titre + action) et contenu.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    this.icon,
    required this.title,
    this.trailing,
    required this.child,
    this.padding,
    this.subtitle,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding ?? const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (icon != null) ...[
              Icon(icon, size: 19, color: Brand.navy),
              const SizedBox(width: 9),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w800, color: Brand.navy)),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(subtitle!,
                          style: const TextStyle(fontSize: 12, color: Brand.inkSoft)),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ]),
          const SizedBox(height: 14),
          child,
        ]),
      ),
    );
  }
}

/// Bandeau contextuel (information, avertissement, erreur, succès).
class Callout extends StatelessWidget {
  const Callout({
    super.key,
    required this.message,
    this.title,
    this.tone = CalloutTone.info,
    this.action,
  });

  final String message;
  final String? title;
  final CalloutTone tone;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final (color, soft, icon) = switch (tone) {
      CalloutTone.info => (Brand.navy, const Color(0xFFEEF2FB), Icons.info_outline),
      CalloutTone.success => (Brand.ok, Brand.okSoft, Icons.check_circle_outline),
      CalloutTone.warning => (Brand.warn, Brand.warnSoft, Icons.warning_amber_rounded),
      CalloutTone.error => (Brand.bad, Brand.badSoft, Icons.error_outline),
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 11),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (title != null) ...[
              Text(title!,
                  style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13)),
              const SizedBox(height: 3),
            ],
            Text(message,
                style: const TextStyle(fontSize: 12.5, height: 1.45, color: Brand.ink)),
          ]),
        ),
        if (action != null) ...[const SizedBox(width: 12), action!],
      ]),
    );
  }
}

enum CalloutTone { info, success, warning, error }

/// État vide : ce qui manque, et quoi faire ensuite.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 34, color: const Color(0xFFB4BDD2)),
          const SizedBox(height: 10),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w700, color: Brand.ink)),
          if (message != null) ...[
            const SizedBox(height: 4),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Text(message!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, color: Brand.inkSoft, height: 1.45)),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 14), action!],
        ]),
      ),
    );
  }
}

/// Ligne « libellé : valeur », utilisée par les panneaux d'information.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.mono = false,
    this.copyable = false,
    this.labelWidth = 118,
  });

  final String label;
  final String value;
  final bool mono;
  final bool copyable;
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: labelWidth,
          child: Text(label,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Brand.inkSoft)),
        ),
        Expanded(
          child: SelectableText(
            value,
            style: TextStyle(
              fontSize: copyable || mono ? 12.5 : 13,
              fontFamily: mono ? 'Consolas' : null,
              color: Brand.ink,
              height: 1.4,
            ),
          ),
        ),
        if (copyable)
          CopyButton(text: value, compact: true),
      ]),
    );
  }
}

/// Bouton « copier » avec retour visuel immédiat.
class CopyButton extends StatefulWidget {
  const CopyButton({super.key, required this.text, this.compact = false, this.label = 'Copier'});

  final String text;
  final bool compact;
  final String label;

  @override
  State<CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<CopyButton> {
  bool _done = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    setState(() => _done = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) setState(() => _done = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final icon = Icon(_done ? Icons.check : Icons.copy_rounded,
        size: 15, color: _done ? Brand.ok : Brand.inkSoft);
    if (widget.compact) {
      return IconButton(
        onPressed: _copy,
        icon: icon,
        tooltip: _done ? 'Copié' : widget.label,
        visualDensity: VisualDensity.compact,
      );
    }
    return TextButton.icon(
      onPressed: _copy,
      icon: icon,
      label: Text(_done ? 'Copié' : widget.label,
          style: TextStyle(color: _done ? Brand.ok : Brand.navy)),
    );
  }
}

/// Vue de logs façon terminal, alimentée par une liste ou un flux.
class LogView extends StatefulWidget {
  const LogView({super.key, required this.entries, this.maxLines = 300, this.autoScroll = true});

  final List<LogEntry> entries;
  final int maxLines;
  final bool autoScroll;

  @override
  State<LogView> createState() => _LogViewState();
}

class _LogViewState extends State<LogView> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(covariant LogView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.autoScroll && widget.entries.length != oldWidget.entries.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
        }
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Color _color(LogLevel level) => switch (level) {
        LogLevel.command => Brand.amber,
        LogLevel.success => const Color(0xFF57D999),
        LogLevel.warn => const Color(0xFFFFC94D),
        LogLevel.error => const Color(0xFFFF8A8A),
        LogLevel.info => const Color(0xFFC6CEE6),
      };

  String _prefix(LogLevel level) => switch (level) {
        LogLevel.command => '\$',
        LogLevel.success => '✓',
        LogLevel.warn => '!',
        LogLevel.error => '×',
        LogLevel.info => '·',
      };

  @override
  Widget build(BuildContext context) {
    final shown = widget.entries.length > widget.maxLines
        ? widget.entries.sublist(widget.entries.length - widget.maxLines)
        : widget.entries;
    return Container(
      decoration: BoxDecoration(color: Brand.navyDeep, borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Scrollbar(
        controller: _scroll,
        child: ListView.builder(
          controller: _scroll,
          shrinkWrap: true,
          physics: const ClampingScrollPhysics(),
          itemCount: shown.length,
          itemBuilder: (context, i) {
            final entry = shown[i];
            return SelectableText(
              '${_prefix(entry.level)} ${entry.message}',
              style: TextStyle(
                fontFamily: 'Consolas',
                fontSize: 12.5,
                height: 1.4,
                color: _color(entry.level),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Indicateur d'activité compact, aligné sur le texte.
class InlineSpinner extends StatelessWidget {
  const InlineSpinner({super.key, this.color = Colors.white, this.size = 15});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(strokeWidth: 2, color: color),
      );
}

/// Bandeau affiché lorsque le binaire du CLI est introuvable.
class CliMissingBanner extends StatelessWidget {
  const CliMissingBanner({super.key, required this.error, required this.onRetry});

  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Panel(
      icon: Icons.link_off,
      title: 'Flutter Go CLI introuvable',
      subtitle: 'Flutter Go Desktop pilote le CLI installé sur le poste.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Callout(
          tone: CalloutTone.warning,
          message: error ?? 'Aucun exécutable « fluttergo » détecté.',
        ),
        const SizedBox(height: 14),
        const Text(
          'Installez Flutter Go avec l’installateur officiel (le CLI est ajouté au '
          'PATH utilisateur), ou indiquez son chemin dans Paramètres → Chemin manuel.',
          style: TextStyle(fontSize: 12.5, color: Brand.inkSoft, height: 1.45),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Redétecter le CLI'),
        ),
      ]),
    );
  }
}
