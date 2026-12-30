import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../screens/compose_screen.dart' show shareToMedia;
import '../screens/post_card.dart' show StatStrip;
import '../theme.dart';
import 'besin.dart';
import 'parcalar.dart';
import 'tanima.dart';

/// Tabaktaki yiyecekleri bulur; düzeltilip güne eklenir.
class TabakEkrani extends StatefulWidget {
  final String yol;
  const TabakEkrani(this.yol, {super.key});
  @override
  State<TabakEkrani> createState() => _TabakEkraniState();
}

class _TabakEkraniState extends State<TabakEkrani> {
  List<Parca>? _parcalar;
  List<(Besin, double)> _benzer = const [];
  bool _eklendi = false;
  String? _hata;

  @override
  void initState() {
    super.initState();
    _bak();
  }

  Future<void> _bak() async {
    try {
      final p = tabaktan(await Tanima.tabak(widget.yol));
      if (!mounted) return;
      setState(() => _parcalar = p);
      final y = yemekTahmini(await Tanima.yemek(widget.yol));
      if (mounted) setState(() => _benzer = y.where((e) => e.$2 >= .25).toList());
    } catch (e) {
      debugPrint('Tabak okunamadı: $e');
      if (mounted) {
        setState(() {
          _parcalar ??= [];
          _hata = 'Fotoğraf okunamadı. Yediklerini elle ekleyebilirsin.';
        });
      }
    }
  }

  Future<void> _ekle() async {
    final b = await besinSec(context);
    if (b != null && mounted) setState(() => _parcalar!.add(Parca(b, b.porsiyon)));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = _parcalar;
    double t(double Function(Parca) f) => (p ?? const []).fold(0.0, (a, x) => a + f(x));
    final kcal = t((x) => x.kcal).round(), protein = t((x) => x.protein).round();
    final hedef = store.targets?.calories ?? 0;
    final kalan = hedef - store.kcalToday - (_eklendi ? 0 : kcal);
    return Scaffold(
      appBar: kameraBasligi('Tabağın'),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          TaramaFotosu(widget.yol, isleniyor: p == null),
          if (p != null) ...[
            const SizedBox(height: 18),
            if (_hata != null || p.isEmpty)
              Text(
                  _hata ??
                      'Bu fotoğrafta yiyecek seçemedim. Tabağa yukarıdan ve yakından çekmeyi dene '
                          'ya da elle ekle.',
                  style: MFText.body)
            else ...[
              StatStrip(stats: [
                ('Kalori', '$kcal kcal'),
                ('Protein', '$protein g'),
                ('Karbonhidrat', '${t((x) => x.karb).round()} g'),
                ('Yağ', '${t((x) => x.yag).round()} g'),
              ]),
              if (hedef > 0) ...[
                const SizedBox(height: 8),
                Text(
                    kalan >= 0
                        ? 'Bunu yiyince bugün $kalan kcal hakkın kalır.'
                        : 'Bununla günlük hedefini ${-kalan} kcal aşarsın.',
                    style: MFText.body),
              ],
            ],
            if (_benzer.isNotEmpty && !_eklendi) ...[
              const SizedBox(height: 18),
              Text('Tek bir yemekse', style: MFText.heading),
              const SizedBox(height: 6),
              Wrap(spacing: 8, children: [
                for (final (b, puan) in _benzer)
                  ActionChip(
                    label: Text('${b.ad}, %${(puan * 100).round()}'),
                    shape: const StadiumBorder(),
                    backgroundColor: MFColors.bg,
                    side: BorderSide(color: MFColors.line),
                    labelStyle:
                        TextStyle(fontWeight: FontWeight.w800, color: MFColors.text),
                    onPressed: () => setState(() => _parcalar = [Parca(b, b.porsiyon)]),
                  ),
              ]),
            ],
            const SizedBox(height: 12),
            for (final x in p)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration:
                    BoxDecoration(border: Border(bottom: BorderSide(color: MFColors.line))),
                child: Row(children: [
                  Expanded(
                    child: InkWell(
                      onTap: _eklendi
                          ? null
                          : () async {
                              final b = await besinSec(context);
                              if (b != null && mounted) setState(() => x.besin = b);
                            },
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(x.besin.ad,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        Text('${x.kcal.round()} kcal, ${x.protein.round()} g protein',
                            style: MFText.muted),
                      ]),
                    ),
                  ),
                  if (_eklendi)
                    Text('${x.gram} g', style: MFText.body)
                  else ...[
                    GramSecici(gram: x.gram, onDegis: (g) => setState(() => x.gram = g)),
                    IconButton(
                        tooltip: '${x.besin.ad} çıkar',
                        onPressed: () => setState(() => p.remove(x)),
                        icon: Icon(Icons.close_rounded, color: MFColors.textSoft)),
                  ],
                ]),
              ),
            if (!_eklendi) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                    onPressed: _ekle,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Yiyecek ekle')),
              ),
              if (p.isNotEmpty)
                Text('Gramlar fotoğraftan tahmindir. Yanlışsa ada ya da grama dokunup düzelt.',
                    style: MFText.muted),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: p.isEmpty || _eklendi
                  ? null
                  : () async {
                      setState(() => _eklendi = true);
                      await store.addMeal(
                          MealEntry(ogunAdi(p), kcal, protein, DateTime.now()));
                    },
              child: Text(_eklendi ? 'Güne eklendi' : 'Yedim, güne ekle'),
            ),
            if (p.isNotEmpty)
              Center(
                child: TextButton.icon(
                  onPressed: () async {
                    final foto = await File(widget.yol).readAsBytes();
                    if (!context.mounted) return;
                    await shareToMedia(context,
                        tag: 'yemek',
                        text: ogunAdi(p),
                        photos: [foto],
                        stats: [('Kalori', '$kcal kcal'), ('Protein', '$protein g')]);
                  },
                  icon: const Icon(Icons.ios_share_rounded, size: 18),
                  label: const Text('Medyada paylaş'),
                ),
              ),
          ],
        ]),
      ),
    );
  }
}
