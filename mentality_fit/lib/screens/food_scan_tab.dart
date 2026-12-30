import 'package:material_ui/material_ui.dart';

import '../data/future_services.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';

const foodScanLocked = true;

class FoodScanTab extends StatelessWidget {
  const FoodScanTab({super.key});
  @override
  Widget build(BuildContext context) {
    const body = _FoodScanBody();
    if (!foodScanLocked) return body;
    return const ComingSoonOverlay(
      icon: Icons.photo_camera,
      title: 'Kamerayla yemek analizi',
      description:
          'Yemeğini kameraya göster; ne kadar faydalı ya da zararlı olduğunu ve yemeli misin söyleyelim.',
      child: body,
    );
  }
}

class _FoodScanBody extends StatefulWidget {
  const _FoodScanBody();
  @override
  State<_FoodScanBody> createState() => _FoodScanBodyState();
}

class _FoodScanBodyState extends State<_FoodScanBody> {
  final FoodAnalyzer _analyzer = DemoFoodAnalyzer();
  FoodAnalysis? _result;
  bool _busy = false;

  Future<void> _scan() async {
    setState(() => _busy = true);
    // Kamera paketi bağlanınca buraya çekilen fotoğrafın baytları gelecek.
    final r = await _analyzer.analyze(const [],
        userGoal: StoreScope.of(context).profile.goal);
    if (!mounted) return;
    setState(() {
      _result = r;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
        const Text('Yemek Tarayıcı',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: MFColors.text)),
        const SizedBox(height: 16),
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: MFColors.surface,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Center(
              child: Icon(Icons.center_focus_weak, size: 120, color: MFColors.bright),
            ),
          ),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _busy ? null : _scan,
          icon: const Icon(Icons.photo_camera),
          label: const Text('Yemeği analiz et'),
        ),
        if (r != null) ...[
          const SizedBox(height: 14),
          MFCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(r.foodName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
              Text('Sağlık puanı: ${r.healthScore}/100 · ${r.verdictText}'),
              for (final b in r.benefits) Text('+ $b'),
              for (final x in r.risks) Text('− $x'),
            ]),
          ),
        ],
      ]),
    );
  }
}
