import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../kopru/mutfak.dart';
import '../tarif_kutusu/models.dart' show Recipe;
import '../theme.dart';
import 'barkod_ekrani.dart';
import 'dolap_ekrani.dart';
import 'fis.dart';
import 'fis_ekrani.dart';
import 'parcalar.dart';
import 'tabak_ekrani.dart';
import 'tanima.dart';

/// Kamera sekmesi: tabak, buzdolabı, barkod ve fiş okuma.
class KameraTab extends StatefulWidget {
  final bool active;
  const KameraTab({super.key, required this.active});
  @override
  State<KameraTab> createState() => _KameraTabState();
}

class _KameraTabState extends State<KameraTab> {
  int _dolap = 0;
  List<(Recipe, List<String>)> _tarifler = const [];

  @override
  void didUpdateWidget(KameraTab old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _yenile();
  }

  Future<void> _yenile() async {
    final m = await Mutfak.ac(StoreScope.of(context));
    final d = await m.dolap();
    final t = await m.tarifler(enCok: 3);
    if (mounted) {
      setState(() {
        _dolap = d.length;
        _tarifler = t;
      });
    }
  }

  Future<void> _ac(Widget ekran) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ekran));
    if (mounted) await _yenile();
  }

  Future<void> _tabak() async {
    final yol = (await taramaFotosu(context)).firstOrNull;
    if (yol != null && mounted) await _ac(TabakEkrani(yol));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final hedef = store.targets?.calories ?? 0;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 18, 16, 28),
      children: [
        Text('Kamera', style: MFText.title),
        const SizedBox(height: 14),
        Material(
          color: MFColors.accent,
          borderRadius: BorderRadius.circular(26),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _tabak,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.photo_camera_rounded, size: 44, color: MFColors.onAccent),
                const SizedBox(height: 34),
                const Text('Tabağını tara',
                    style: TextStyle(
                        fontSize: 30,
                        height: 1.1,
                        letterSpacing: -.8,
                        fontWeight: FontWeight.w900,
                        color: MFColors.onAccent)),
                const SizedBox(height: 6),
                const Text(
                    'Karışık tabakta ne varsa ayrı ayrı bulur, kalorisini ve proteinini hesaplar.',
                    style: TextStyle(fontSize: 15, height: 1.4, color: MFColors.onAccent)),
                if (hedef > 0) ...[
                  const SizedBox(height: 14),
                  Text('Bugün ${store.kcalToday} / $hedef kcal',
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, color: MFColors.onAccent)),
                ],
              ]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
            Expanded(
              child: _Kutu(
                  icon: Icons.kitchen_rounded,
                  ad: 'Buzdolabı',
                  alt: _dolap == 0 ? 'Rafları çek, tarif çıksın' : 'Dolabında $_dolap malzeme var',
                  onTap: () => _ac(const DolapEkrani())),
            ),
            Expanded(
              child: _Kutu(
                  icon: Icons.qr_code_scanner_rounded,
                  ad: 'Barkod ve QR',
                  alt: 'Paketli ürünün değerleri',
                  onTap: () => _ac(const BarkodEkrani())),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        _Kutu(
            icon: Icons.receipt_long_rounded,
            ad: 'Market fişi',
            alt: store.buAyMarket == 0
                ? 'Aldıkların dolabına, harcaman aylık toplama yazılsın'
                : 'Bu ay ${tl(store.buAyMarket)}',
            onTap: () => _ac(const FislerEkrani())),
        if (_tarifler.isNotEmpty) ...[
          const SizedBox(height: 26),
          Text('Dolabındakilerle', style: MFText.heading),
          const SizedBox(height: 4),
          TarifListesi(_tarifler),
        ],
        const SizedBox(height: 22),
        _ModelSatiri(active: widget.active),
        const SizedBox(height: 14),
        Text(
            'Fotoğrafların telefonda işlenir, hiçbir yere gönderilmez. Barkod aranırken yalnızca '
            'barkodun sayısı gönderilir.',
            style: MFText.muted),
      ],
    );
  }
}

class _Kutu extends StatelessWidget {
  final IconData icon;
  final String ad;
  final String alt;
  final VoidCallback onTap;
  const _Kutu({required this.icon, required this.ad, required this.alt, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: MFColors.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 32, color: MFColors.bright),
              const SizedBox(height: 18),
              Text(ad, style: MFText.heading),
              const SizedBox(height: 2),
              Text(alt, style: MFText.muted),
            ]),
          ),
        ),
      );
}

/// Türk yemekleri modelini indirme satırı; model inince kaybolur.
class _ModelSatiri extends StatefulWidget {
  final bool active;
  const _ModelSatiri({required this.active});
  @override
  State<_ModelSatiri> createState() => _ModelSatiriState();
}

class _ModelSatiriState extends State<_ModelSatiri> {
  ({bool hazir, bool iniyor, double oran, String? hata})? _d;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _bak();
  }

  @override
  void didUpdateWidget(_ModelSatiri old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _bak();
  }

  Future<void> _bak() async {
    final d = await Tanima.modelDurumu();
    if (!mounted) return;
    setState(() => _d = d);
    _t?.cancel();
    if (d.iniyor && widget.active) _t = Timer(const Duration(milliseconds: 700), _bak);
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null || d.hazir) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
      decoration: BoxDecoration(
          border: Border.all(color: MFColors.line), borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Türk yemeklerini de tanı',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text(
                  d.hata ??
                      'Mantı, lahmacun, menemen gibi 25 yemek. Bir kez 62 MB iner, sonra '
                          'internet gerekmez.',
                  style: MFText.muted),
            ]),
          ),
          if (!d.iniyor)
            TextButton(
                onPressed: () async {
                  await Tanima.modelIndir();
                  await _bak();
                },
                child: Text(d.hata == null ? 'İndir' : 'Yeniden dene')),
        ]),
        if (d.iniyor) ...[
          const SizedBox(height: 10),
          LinearProgressIndicator(
              value: d.oran.clamp(0, 1),
              color: MFColors.accent,
              backgroundColor: MFColors.tile,
              semanticsLabel: 'Model iniyor'),
        ],
      ]),
    );
  }
}
