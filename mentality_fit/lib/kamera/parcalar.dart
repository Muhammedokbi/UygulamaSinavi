import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/topluluk.dart' show foldTr;
import '../kopru/mutfak.dart';
import '../tarif_kutusu/models.dart' show Recipe;
import '../tarif_kutusu/tarif_kutusu.dart' show acilacakTarif;
import '../theme.dart';
import 'besin.dart';

AppBar kameraBasligi(String ad) => AppBar(
    backgroundColor: MFColors.bg,
    title: Text(ad, style: const TextStyle(fontWeight: FontWeight.w800)));

/// Taranan fotoğraf; işlenirken üstünde durum yazısı durur.
class TaramaFotosu extends StatelessWidget {
  final String yol;
  final bool isleniyor;
  final double boy;
  const TaramaFotosu(this.yol, {super.key, this.isleniyor = false, this.boy = 240});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: SizedBox(
          height: boy,
          width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [
            Image.file(File(yol),
                fit: BoxFit.cover,
                cacheWidth: 1080,
                semanticLabel: 'Taranan fotoğraf',
                errorBuilder: (_, _, _) => ColoredBox(color: MFColors.tile)),
            if (isleniyor)
              const ColoredBox(
                color: Color(0x99000000),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  CircularProgressIndicator(color: MFDark.text),
                  SizedBox(height: 14),
                  Text('Bakıyorum',
                      style: TextStyle(color: MFDark.text, fontWeight: FontWeight.w800)),
                ]),
              ),
          ]),
        ),
      );
}

/// Yiyecek seçme listesi; aranan yoksa değerleri elle girilir.
Future<Besin?> besinSec(BuildContext context) => showModalBottomSheet<Besin>(
      context: context,
      backgroundColor: MFColors.bg,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _BesinSec(),
    );

class _BesinSec extends StatefulWidget {
  const _BesinSec();
  @override
  State<_BesinSec> createState() => _BesinSecState();
}

class _BesinSecState extends State<_BesinSec> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final liste = tumBesinler.where((b) => foldTr(b.ad).contains(foldTr(_q))).toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v.trim()),
              decoration: const InputDecoration(
                  hintText: 'Yiyecek ara', prefixIcon: Icon(Icons.search_rounded)),
            ),
          ),
          Expanded(
            child: ListView(children: [
              for (final b in liste)
                ListTile(
                  title: Text(b.ad, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('100 g: ${b.kcal.round()} kcal, ${b.protein.round()} g protein'),
                  onTap: () => Navigator.pop(context, b),
                ),
              ListTile(
                leading: const Icon(Icons.edit_rounded, color: MFColors.bright),
                title: Text(_q.isEmpty ? 'Kendim gireyim' : '"$_q" değerlerini kendim gireyim',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                onTap: () async {
                  final b = await besinGir(context, ad: _q);
                  if (b != null && context.mounted) Navigator.pop(context, b);
                },
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Paketin arkasındaki "100 g için" değerleri elle girme.
Future<Besin?> besinGir(BuildContext context, {String ad = ''}) => showDialog<Besin>(
    context: context, builder: (_) => _BesinGir(ad: ad));

class _BesinGir extends StatefulWidget {
  final String ad;
  const _BesinGir({required this.ad});
  @override
  State<_BesinGir> createState() => _BesinGirState();
}

class _BesinGirState extends State<_BesinGir> {
  late final _k = [
    for (final t in [widget.ad, '', '', '', '']) TextEditingController(text: t)
  ];
  String? _hata;

  @override
  void dispose() {
    for (final c in _k) {
      c.dispose();
    }
    super.dispose();
  }

  void _tamam() {
    final s = [
      for (final c in _k.skip(1))
        c.text.trim().isEmpty ? 0.0 : double.tryParse(c.text.trim().replaceAll(',', '.')) ?? -1
    ];
    final ad = _k[0].text.trim();
    if (ad.isEmpty || _k[1].text.trim().isEmpty) {
      return setState(() => _hata = 'Ürünün adını ve kalorisini yaz.');
    }
    if (s[0] < 0 || s[0] > 905 || s.skip(1).any((v) => v < 0 || v > 100)) {
      return setState(() => _hata = '100 gramda en çok 900 kcal ve 100 g olabilir.');
    }
    Navigator.pop(context, Besin(ad, 100, s[0], s[1], s[2], s[3]));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: MFColors.bg,
        scrollable: true,
        title: const Text('100 gramındaki değerler'),
        content: Column(mainAxisSize: MainAxisSize.min, spacing: 10, children: [
          for (final (i, ad)
              in const ['Ürün adı', 'Kalori (kcal)', 'Protein (g)', 'Karbonhidrat (g)', 'Yağ (g)']
                  .indexed)
            TextField(
              controller: _k[i],
              keyboardType:
                  i == 0 ? TextInputType.text : const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: ad, isDense: true),
            ),
          if (_hata != null)
            Text(_hata!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
          TextButton(onPressed: _tamam, child: const Text('Tamam')),
        ],
      );
}

/// Dolap malzemesi seçme; seçilenin anahtarı döner.
Future<String?> malzemeSec(BuildContext context, Mutfak m) => showModalBottomSheet<String>(
      context: context,
      backgroundColor: MFColors.bg,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _MalzemeSec(m),
    );

class _MalzemeSec extends StatefulWidget {
  final Mutfak m;
  const _MalzemeSec(this.m);
  @override
  State<_MalzemeSec> createState() => _MalzemeSecState();
}

class _MalzemeSecState extends State<_MalzemeSec> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final b = widget.m.book;
    final liste = b.foods.keys
        .where((f) => f != 'Water' && foldTr(b.label(f)).contains(foldTr(_q)))
        .toList()
      ..sort((x, y) => foldTr(b.label(x)).compareTo(foldTr(b.label(y))));
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .7,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              decoration: const InputDecoration(
                  hintText: 'Malzeme ara', prefixIcon: Icon(Icons.search_rounded)),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: liste.length,
              itemBuilder: (_, i) => ListTile(
                  title: Text(b.label(liste[i]),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () => Navigator.pop(context, liste[i])),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Dolapla yapılabilecek tarifler; dokununca Yemek bölümünde açılır.
class TarifListesi extends StatelessWidget {
  final List<(Recipe, List<String>)> tarifler;
  const TarifListesi(this.tarifler, {super.key});
  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (r, eksik) in tarifler)
          InkWell(
            onTap: () {
              Navigator.of(context, rootNavigator: true).popUntil((x) => x.isFirst);
              acilacakTarif.value = r.id;
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset('assets/tarif_kutusu/images/food_${r.id}.webp',
                      width: 64,
                      height: 64,
                      cacheWidth: 200,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => Container(
                          width: 64,
                          height: 64,
                          color: MFColors.tile,
                          child: Icon(Icons.restaurant_rounded, color: MFColors.textSoft))),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.name,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                        eksik.isEmpty
                            ? '${r.minutes} dk, hepsi dolabında'
                            : 'Eksik: ${eksik.take(3).join(', ')}'
                                '${eksik.length > 3 ? ' ve ${eksik.length - 3} şey daha' : ''}',
                        style: MFText.muted),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: MFColors.textSoft),
              ]),
            ),
          ),
      ]);
}

/// Eksi, değer, artı.
class GramSecici extends StatelessWidget {
  final int gram;
  final String birim;
  final ValueChanged<int> onDegis;
  const GramSecici(
      {super.key, required this.gram, required this.onDegis, this.birim = 'g'});

  Future<void> _yaz(BuildContext context) async {
    final c = TextEditingController(text: '$gram');
    final v = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: MFColors.bg,
        title: Text(birim == 'g' ? 'Kaç gram?' : 'Kaç ml?'),
        content: TextField(
            controller: c,
            autofocus: true,
            keyboardType: TextInputType.number,
            onSubmitted: (t) => Navigator.pop(d, int.tryParse(t))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d, int.tryParse(c.text)), child: const Text('Tamam')),
        ],
      ),
    );
    if (v != null) onDegis(v.clamp(1, 3000));
  }

  @override
  Widget build(BuildContext context) {
    final adim = gram >= 100 ? 25 : gram > 20 ? 10 : 5;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
          tooltip: 'Azalt',
          onPressed: gram <= 5 ? null : () => onDegis((gram - adim).clamp(5, 3000)),
          icon: const Icon(Icons.remove_circle_outline_rounded)),
      InkWell(
        onTap: () => _yaz(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 54, minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: Text('$gram $birim',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          ),
        ),
      ),
      IconButton(
          tooltip: 'Artır',
          onPressed: () => onDegis((gram + adim).clamp(5, 3000)),
          icon: const Icon(Icons.add_circle_outline_rounded, color: MFColors.bright)),
    ]);
  }
}

/// Fotoğraf üstüne yazılı kapak.
class FotoKapak extends StatelessWidget {
  final String foto;
  final String ad;
  final String alt;
  final double boy;
  final double adBoyu;
  final VoidCallback? onTap;
  const FotoKapak(
      {super.key,
      required this.foto,
      required this.ad,
      required this.alt,
      this.boy = 176,
      this.adBoyu = 24,
      this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: MFDark.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Ink.image(
          image: AssetImage(foto),
          fit: BoxFit.cover,
          onImageError: (_, _) {},
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: BoxConstraints(minHeight: boy),
              alignment: Alignment.bottomLeft,
              padding: const EdgeInsets.fromLTRB(18, 60, 18, 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [.2, .62, 1],
                    colors: [
                      MFDark.bg.withValues(alpha: 0),
                      MFDark.bg.withValues(alpha: .62),
                      MFDark.bg.withValues(alpha: .9),
                    ]),
              ),
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ad,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: adBoyu,
                            height: 1.15,
                            letterSpacing: -.4,
                            fontWeight: FontWeight.w900,
                            color: MFDark.text)),
                    const SizedBox(height: 3),
                    Text(alt,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, color: MFDark.text)),
                  ]),
            ),
          ),
        ),
      );
}
