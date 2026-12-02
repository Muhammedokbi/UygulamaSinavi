import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme.dart';

class DemoBadge extends StatelessWidget {
  final bool onOrange;
  const DemoBadge({super.key, this.onOrange = false});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: onOrange ? MFColors.paper.withValues(alpha: 0.18) : MFColors.peach,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text('Demo sürümü',
          style: TextStyle(
              color: onOrange ? MFColors.paper : MFColors.ember,
              fontSize: 12,
              fontWeight: FontWeight.w800)),
    );
  }
}

/// Beyaz içerik yüzeyi.
class MFCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final double radius;
  const MFCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(18),
      this.color = MFColors.paper,
      this.radius = 22});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius)),
      child: child,
    );
  }
}

/// Google ile giriş butonu (beyaz zemin, çok renkli G harfi).
class GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool busy;
  const GoogleSignInButton({super.key, required this.onPressed, this.busy = false});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: OutlinedButton(
        onPressed: busy ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: MFColors.paper,
          foregroundColor: MFColors.ink,
          side: const BorderSide(color: MFColors.line, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 3, color: MFColors.blaze))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                ShaderMask(
                  shaderCallback: (r) => const SweepGradient(colors: [
                    Color(0xFFEA4335),
                    Color(0xFFFBBC05),
                    Color(0xFF34A853),
                    Color(0xFF4285F4),
                    Color(0xFFEA4335),
                  ]).createShader(r),
                  child: const Text('G',
                      style: TextStyle(
                          fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
                ),
                const SizedBox(width: 12),
                const Text('Google ile giriş yap',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ]),
      ),
    );
  }
}

/// "İlerlemeni kaydet" sorusu. Giriş yapılırsa true döner.
Future<bool> showSaveProgressSheet(BuildContext context) async {
  final store = StoreScope.of(context);
  store.markAskedToSignIn();
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: MFColors.cream,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    builder: (ctx) => ListenableBuilder(
      listenable: store,
      builder: (ctx, _) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 28),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                    color: MFColors.line, borderRadius: BorderRadius.circular(4))),
          ),
          const SizedBox(height: 22),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
                color: MFColors.blaze, borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.cloud_done_rounded, color: MFColors.paper, size: 30),
          ),
          const SizedBox(height: 16),
          const Text('İlerlemen kaybolmasın', style: MFText.title),
          const SizedBox(height: 8),
          const Text(
              'Misafir olarak girdiğin setler uygulamayı kapatınca silinir. '
              'Setlerini, serini ve rekorlarını saklamak için Google ile giriş yap.',
              style: MFText.muted),
          const SizedBox(height: 22),
          GoogleSignInButton(
            busy: store.signingIn,
            onPressed: () async {
              final ok = await store.signInWithGoogle();
              if (ctx.mounted) Navigator.pop(ctx, ok);
            },
          ),
          const SizedBox(height: 6),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              style: TextButton.styleFrom(foregroundColor: MFColors.inkSoft),
              child: const Text('Şimdilik misafir devam et',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    ),
  );
  if (result == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Giriş yapıldı. Setlerin artık kaydediliyor.')));
  }
  return result ?? false;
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
                MFColors.cream.withValues(alpha: 0.2),
                MFColors.cream.withValues(alpha: 0.85),
                MFColors.cream,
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
                color: MFColors.ink, borderRadius: BorderRadius.circular(20)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.lock_rounded, size: 15, color: MFColors.apricot),
              SizedBox(width: 6),
              Text('Gelecekte gelecek',
                  style: TextStyle(
                      color: MFColors.paper, fontWeight: FontWeight.w800, fontSize: 13)),
            ]),
          ),
          const SizedBox(height: 14),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(title, style: MFText.title)),
            const SizedBox(width: 12),
            Icon(icon, size: 40, color: MFColors.blaze),
          ]),
          const SizedBox(height: 8),
          Text(description, style: MFText.muted),
        ]),
      ),
    ]);
  }
}
