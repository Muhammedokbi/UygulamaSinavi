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

/// Geri alınamayan adımdan önce sorar; onaylanırsa true.
Future<bool> confirm(BuildContext context,
        {required String title,
        required String text,
        required String action,
        String stay = 'Vazgeç'}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: MFColors.bg,
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(stay)),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    ) ??
    false;
