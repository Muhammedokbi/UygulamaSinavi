import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../kopru/mutfak.dart';
import '../screens/post_card.dart' show dayLabel;
import '../theme.dart';
import '../widgets/common.dart';
import 'fis.dart';
import 'parcalar.dart';
import 'tanima.dart';

/// Kayıtlı fişler ve bu ayın toplamı.
class FislerEkrani extends StatelessWidget {
  const FislerEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final liste = store.alisverisler.reversed.toList();
    return Scaffold(
      appBar: kameraBasligi('Market fişleri'),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          Text(tl(store.buAyMarket), style: MFText.display.copyWith(fontSize: 38)),
          Text('Bu ay kaydettiğin fişlerin toplamı', style: MFText.muted),
          const SizedBox(height: 18),
          FilledButton.icon(
              onPressed: () => fisTara(context),
              icon: const Icon(Icons.receipt_long_rounded),
              label: const Text('Fiş okut')),
          const SizedBox(height: 14),
          if (liste.isEmpty)
            Text(
                'Fişi düz bir yere koy, tamamı kadraja girsin. Ürünleri ve fiyatlarını okurum; '
                'yiyecekler dolabına eklenir, alışveriş listenden düşer.',
                style: MFText.body),
          for (final a in liste)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              iconColor: MFColors.textSoft,
              title: Row(children: [
                Expanded(
                    child: Text(a.market, style: const TextStyle(fontWeight: FontWeight.w800))),
                Text(tl(a.toplam), style: const TextStyle(fontWeight: FontWeight.w900)),
              ]),
              subtitle: Text('${dayLabel(a.at)}, ${a.urunler.length} ürün'),
              children: [
                for (final (ad, k) in a.urunler)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Expanded(child: Text(ad, style: MFText.body)),
                      Text(tl(k), style: MFText.body),
                    ]),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                      onPressed: () async {
                        if (await confirm(context,
                            title: 'Fiş silinsin mi?',
                            text: 'Toplamdan da düşer. Dolabındaki malzemeler kalır.',
                            action: 'Sil')) {
                          await store.removeAlisveris(a);
                        }
                      },
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Fişi sil')),
                ),
              ],
            ),
        ]),
      ),
    );
  }
}

Future<void> fisTara(BuildContext context) async {
  final yol = (await taramaFotosu(context)).firstOrNull;
  if (yol == null || !context.mounted) return;
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => FisEkrani(yol)));
}

/// Okunan fişin kontrolü ve kaydı.
class FisEkrani extends StatefulWidget {
  final String yol;
  const FisEkrani(this.yol, {super.key});
  @override
  State<FisEkrani> createState() => _FisEkraniState();
}

class _FisEkraniState extends State<FisEkrani> {
  Mutfak? _m;
  List<FisSatiri>? _satirlar;
  String _market = marketler.last;
  DateTime _tarih = DateTime.now();
  int? _fisToplami;
  bool _basladi = false;
  bool _kaydediyor = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_basladi) return;
    _basladi = true;
    _oku(StoreScope.of(context));
  }

  Future<void> _oku(AppStore store) async {
    final m = await Mutfak.ac(store);
    Fis f;
    try {
      f = fisOku(await Tanima.yazi(widget.yol), m.bulucu.bul);
    } catch (e) {
      debugPrint('Fiş okunamadı: $e');
      f = const Fis(null, null, null, []);
    }
    if (!mounted) return;
    setState(() {
      _m = m;
      _satirlar = [...f.satirlar];
      _market = f.market ?? _market;
      _tarih = f.tarih ?? _tarih;
      _fisToplami = f.toplam;
    });
  }

  Future<void> _kaydet(int toplam) async {
    final store = StoreScope.of(context);
    final nav = Navigator.of(context), messenger = ScaffoldMessenger.of(context);
    final ayni = store.alisverisler.any((a) =>
        a.toplam == toplam &&
        a.market == _market &&
        a.at.year == _tarih.year &&
        a.at.month == _tarih.month &&
        a.at.day == _tarih.day);
    if (ayni &&
        !await confirm(context,
            title: 'Bu fiş zaten kayıtlı görünüyor',
            text: 'Aynı market, gün ve tutarda bir fiş var. Yine de eklensin mi?',
            action: 'Ekle')) {
      return;
    }
    if (!mounted) return;
    setState(() => _kaydediyor = true);
    final alinan = _satirlar!.where((s) => s.al).toList();
    final dolaba = {for (final s in alinan) ?s.malzeme};
    await store.addAlisveris(
        Alisveris(_tarih, _market, toplam, [for (final s in alinan) (s.ad, s.tutar)]));
    if (dolaba.isNotEmpty) await _m!.koy(dolaba);
    nav.pop();
    messenger.showSnackBar(SnackBar(
        content: Text(dolaba.isEmpty
            ? 'Fiş kaydedildi.'
            : 'Fiş kaydedildi, ${dolaba.length} malzeme dolabına eklendi.')));
  }

  Future<void> _duzelt(FisSatiri s) async {
    final ad = TextEditingController(text: s.ad);
    final fiyat = TextEditingController(text: tl(s.tutar).replaceAll(' TL', ''));
    final ok = await confirmForm(context, [('Ürün', ad), ('Fiyat (TL)', fiyat)]);
    final v = double.tryParse(fiyat.text.replaceAll('.', '').replaceAll(',', '.'));
    if (!ok || !mounted || v == null || v < 0 || ad.text.trim().isEmpty) return;
    setState(() {
      if (ad.text.trim() != s.ad) s.malzeme = _m!.bulucu.bul(ad.text);
      s
        ..ad = ad.text.trim()
        ..tutar = (v * 100).round();
    });
  }

  @override
  Widget build(BuildContext context) {
    final satirlar = _satirlar;
    final alinan = (satirlar ?? const <FisSatiri>[]).where((s) => s.al).toList();
    final toplam = alinan.fold(0, (t, s) => t + s.tutar);
    final fark = _fisToplami != null && alinan.isNotEmpty && _fisToplami != toplam;
    return Scaffold(
      appBar: kameraBasligi('Fişi kontrol et'),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
          if (satirlar == null)
            TaramaFotosu(widget.yol, isleniyor: true, boy: 420)
          else if (satirlar.isEmpty) ...[
            TaramaFotosu(widget.yol),
            const SizedBox(height: 16),
            Text('Fişte ürün okuyamadım', style: MFText.title),
            const SizedBox(height: 8),
            Text('Fişi düzelt, ışığı artır ve tamamı kadraja girecek şekilde yukarıdan çek.',
                style: MFText.body),
            const SizedBox(height: 18),
            FilledButton(
                onPressed: () async {
                  final yol = (await taramaFotosu(context)).firstOrNull;
                  if (yol != null && context.mounted) {
                    await Navigator.of(context).pushReplacement(
                        MaterialPageRoute<void>(builder: (_) => FisEkrani(yol)));
                  }
                },
                child: const Text('Yeniden çek')),
          ] else ...[
            Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              DropdownButton<String>(
                value: _market,
                underline: const SizedBox.shrink(),
                dropdownColor: MFColors.surface,
                style: MFText.title,
                items: [for (final m in marketler) DropdownMenuItem(value: m, child: Text(m))],
                onChanged: (v) => setState(() => _market = v!),
              ),
              TextButton.icon(
                onPressed: () async {
                  final d = await showDatePicker(
                      context: context,
                      initialDate: _tarih,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now());
                  if (d != null && mounted) setState(() => _tarih = d);
                },
                icon: const Icon(Icons.event_rounded, size: 18),
                label: Text(dayLabel(_tarih)),
              ),
            ]),
            const SizedBox(height: 4),
            Text('Ürüne dokunup düzelt, işaretini kaldırdığın kaydedilmez.', style: MFText.muted),
            const SizedBox(height: 6),
            for (final s in satirlar)
              Container(
                decoration:
                    BoxDecoration(border: Border(bottom: BorderSide(color: MFColors.line))),
                child: Row(children: [
                  Checkbox(
                      value: s.al,
                      activeColor: MFColors.accent,
                      checkColor: MFColors.onAccent,
                      onChanged: (v) => setState(() => s.al = v!)),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () => _duzelt(s),
                        child: Text(s.ad, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                      InkWell(
                        onTap: () async {
                          if (s.malzeme != null) return setState(() => s.malzeme = null);
                          final f = await malzemeSec(context, _m!);
                          if (f != null && mounted) setState(() => s.malzeme = f);
                        },
                        child: Padding(
                          padding: const EdgeInsets.only(top: 2, bottom: 10),
                          child: Row(children: [
                            Icon(
                                s.malzeme == null
                                    ? Icons.add_circle_outline_rounded
                                    : Icons.kitchen_rounded,
                                size: 16,
                                color: s.malzeme == null ? MFColors.textSoft : MFColors.bright),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                  s.malzeme == null
                                      ? 'Dolaba eklenmez'
                                      : 'Dolaba: ${_m!.book.label(s.malzeme!)}',
                                  style: MFText.muted),
                            ),
                          ]),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(width: 10),
                  Text(tl(s.tutar), style: const TextStyle(fontWeight: FontWeight.w800)),
                ]),
              ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: Text('Toplam', style: MFText.heading)),
              Text(tl(toplam), style: MFText.title),
            ]),
            if (fark)
              Text(
                  'Fişte ${tl(_fisToplami!)} yazıyor. İndirim olabilir ya da bir satır eksik okunmuştur.',
                  style: MFText.muted),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: alinan.isEmpty || _kaydediyor ? null : () => _kaydet(toplam),
                child: const Text('Kaydet')),
          ],
        ]),
      ),
    );
  }
}

/// Kısa düzenleme formu; Tamam denirse true.
Future<bool> confirmForm(
        BuildContext context, List<(String, TextEditingController)> alanlar) async =>
    await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: MFColors.bg,
        title: const Text('Düzelt'),
        content: Column(mainAxisSize: MainAxisSize.min, spacing: 10, children: [
          for (final (ad, c) in alanlar)
            TextField(controller: c, decoration: InputDecoration(labelText: ad)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Tamam')),
        ],
      ),
    ) ??
    false;
