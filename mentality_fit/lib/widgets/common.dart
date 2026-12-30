import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class DemoBadge extends StatelessWidget {
  final bool onAccent;
  const DemoBadge({super.key, this.onAccent = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: onAccent ? MFColors.onAccent.withValues(alpha: 0.18) : MFColors.tile,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text('Demo sürümü',
          style: TextStyle(
              color: onAccent ? MFColors.onAccent : MFColors.textSoft,
              fontSize: 12,
              fontWeight: FontWeight.w800)),
    );
  }
}

/// İçerik yüzeyi.
class MFCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color; // boşsa [MFColors.surface]
  final double radius;
  const MFCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(18),
      this.color,
      this.radius = 22});
  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? MFColors.surface,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Henüz açılmamış bir bölüme girmeden, ne geleceğini anlatır.
Future<void> showFutureSheet(BuildContext context,
        {required IconData icon,
        required String title,
        required List<(IconData, String)> items}) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: MFColors.bg,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FutureBadge(),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: Text(title, style: MFText.title)),
                  Icon(icon, size: 40, color: MFColors.bright),
                ]),
                const SizedBox(height: 16),
                for (final (i, text) in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(children: [
                      Icon(i, color: MFColors.textSoft),
                      const SizedBox(width: 14),
                      Expanded(child: Text(text, style: MFText.body)),
                    ]),
                  ),
                const SizedBox(height: 6),
                FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam')),
              ]),
        ),
      ),
    );

/// Koyu "Gelecekte" etiketi.
class FutureBadge extends StatelessWidget {
  final String text;
  const FutureBadge({super.key, this.text = 'Gelecekte'});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration:
            BoxDecoration(color: MFColors.text, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_rounded, size: 15, color: MFColors.surface),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text,
                style: TextStyle(
                    color: MFColors.surface, fontWeight: FontWeight.w800, fontSize: 13)),
          ),
        ]),
      );
}

/// Bir sekmenin önizlemesini gösterir, üstüne "Gelecekte gelecek" kilidi koyar.
/// Altındaki ekran gerçek altyapıyla kurulu; kilit kalkınca doğrudan çalışır.
class ComingSoonOverlay extends StatelessWidget {
  final Widget child;
  final String title;
  final String description;
  final IconData icon;
  const ComingSoonOverlay({
    super.key,
    required this.child,
    required this.title,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      IgnorePointer(child: child),
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, .35, .6],
              colors: [
                MFColors.bg.withValues(alpha: 0.2),
                MFColors.bg.withValues(alpha: 0.85),
                MFColors.bg,
              ],
            ),
          ),
        ),
      ),
      Positioned(
        left: 20,
        right: 20,
        bottom: 24,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const FutureBadge(text: 'Gelecekte gelecek'),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(title, style: MFText.title)),
            const SizedBox(width: 12),
            Icon(icon, size: 40, color: MFColors.bright),
          ]),
          const SizedBox(height: 8),
          Text(description, style: MFText.muted),
        ]),
      ),
    ]);
  }
}
