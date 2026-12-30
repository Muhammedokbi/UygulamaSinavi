import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/store.dart';
import '../kopru/mutfak.dart';
import '../screens/post_card.dart' show StatStrip;
import '../theme.dart';
import 'besin.dart';
import 'fis.dart';
import 'parcalar.dart';
import 'tanima.dart';
import 'urun.dart';

/// Barkod ve karekod okuyucu.
class BarkodEkrani extends StatefulWidget {
  const BarkodEkrani({super.key});
  @override
  State<BarkodEkrani> createState() => _BarkodEkraniState();
}

class _BarkodEkraniState extends State<BarkodEkrani> {
  final _kamera = MobileScannerController(formats: const [
    BarcodeFormat.ean13,
    BarcodeFormat.ean8,
    BarcodeFormat.upcA,
    BarcodeFormat.upcE,
    BarcodeFormat.qrCode,
    BarcodeFormat.dataMatrix,
    BarcodeFormat.code128,
  ]);
  bool _acik = false; // sonuç gösteriliyor

  @override
  void dispose() {
    _kamera.dispose();
    super.dispose();
  }

  Future<void> _okundu(String ham) async {
    if (_acik || ham.trim().isEmpty) return;
    _acik = true;
    HapticFeedback.mediumImpact();
    await _kamera.pause();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: MFColors.bg,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => switch (Kod.oku(ham)) {
        UrunKodu(:final gtin) => UrunKarti(gtin),
        final YaziKodu k => _YaziKarti(k),
      },
    );
    _acik = false;
    if (mounted) await _kamera.start();
  }

  Future<void> _elle() async {
    final c = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: MFColors.bg,
        title: const Text('Barkodun altındaki sayı'),
        content: TextField(
            controller: c,
            autofocus: true,
            keyboardType: TextInputType.number,
            onSubmitted: (t) => Navigator.pop(d, t)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Ara')),
        ],
      ),
    );
    final s = v?.replaceAll(RegExp(r'\s'), '') ?? '';
    if (s.isEmpty || !mounted) return;
    if (!RegExp(r'^\d+$').hasMatch(s) || !gtinGecerli(s)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Bu geçerli bir barkod değil. Sayıyı bir daha kontrol et.')));
      return;
    }
    await _okundu(s);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: MFDark.bg,
        appBar: AppBar(
          backgroundColor: MFDark.bg,
          foregroundColor: MFDark.text,
          leading: const BackButton(color: MFDark.text),
          title: const Text('Barkod ve QR',
              style: TextStyle(color: MFDark.text, fontWeight: FontWeight.w800)),
          actions: [
            IconButton(
                tooltip: 'Flaşı aç ya da kapat',
                onPressed: _kamera.toggleTorch,
                icon: const Icon(Icons.flashlight_on_rounded, color: MFDark.text)),
          ],
        ),
        body: Column(children: [
          Expanded(
            child: Stack(fit: StackFit.expand, children: [
              MobileScanner(
                controller: _kamera,
                onDetect: (c) {
                  final v = c.barcodes.firstOrNull?.rawValue;
                  if (v != null) _okundu(v);
                },
                errorBuilder: (_, e) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                        e.errorCode == MobileScannerErrorCode.permissionDenied
                            ? 'Kamera izni verilmedi. Telefon ayarlarından açabilir ya da sayıyı elle yazabilirsin.'
                            : 'Kamera açılamadı. Sayıyı elle yazabilirsin.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: MFDark.text, fontSize: 16)),
                  ),
                ),
              ),
              IgnorePointer(
                child: Center(
                  child: Container(
                    width: 270,
                    height: 180,
                    decoration: BoxDecoration(
                        border: Border.all(color: MFDark.text, width: 3),
                        borderRadius: BorderRadius.circular(24)),
                  ),
                ),
              ),
            ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Column(children: [
                const Text('Ürünün barkodunu ya da bir QR kodu çerçeveye getir.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: MFDark.text, fontSize: 15)),
                TextButton(
                    onPressed: _elle,
                    style: TextButton.styleFrom(foregroundColor: MFDark.text),
                    child: const Text('Sayıyı elle yaz')),
              ]),
            ),
          ),
        ]),
      );
}

/// QR kodun içindeki yazı; bağlantıysa adresi gösterilir, dokunulmadan açılmaz.
class _YaziKarti extends StatelessWidget {
  final YaziKodu kod;
  const _YaziKarti(this.kod);
  @override
  Widget build(BuildContext context) {
    final u = kod.baglanti;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(u == null ? 'Kodda yazan' : u.host, style: MFText.title),
          const SizedBox(height: 10),
          SelectableText(kod.yazi, style: MFText.body),
          const SizedBox(height: 18),
          if (u != null) ...[
            Text('Adresi tanımıyorsan açma.', style: MFText.muted),
            const SizedBox(height: 10),
            FilledButton(
                onPressed: () async {
                  final m = ScaffoldMessenger.of(context);
                  final n = Navigator.of(context);
                  if (!await Tanima.baglantiAc(u)) {
                    m.showSnackBar(const SnackBar(content: Text('Bağlantı açılamadı.')));
                  }
                  n.pop();
                },
                child: const Text('Tarayıcıda aç')),
          ],
          Center(
            child: TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: kod.yazi));
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Kopyala')),
          ),
        ]),
      ),
    );
  }
}

/// Barkodu okunan ürün: değerleri, güne ya da dolaba ekleme.
class UrunKarti extends StatefulWidget {
  final String gtin;
  const UrunKarti(this.gtin, {super.key});
  @override
  State<UrunKarti> createState() => _UrunKartiState();
}

class _UrunKartiState extends State<UrunKarti> {
  bool _araniyor = true;
  bool _internetYok = false;
  bool _basladi = false;
  String _ad = '';
  Besin? _besin;
  int _gram = 100;
  Mutfak? _m;
  String? _malzeme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_basladi) return;
    _basladi = true;
    _bul(StoreScope.of(context));
  }

  Future<void> _bul(AppStore store) async {
    _m = await Mutfak.ac(store);
    final kayitli = store.urunler[widget.gtin];
    if (kayitli != null) return _goster(kayitli.ad, kayitli);
    if (mounted && !_araniyor) setState(() => _araniyor = true);
    _internetYok = false;
    try {
      final u = await urunAra(widget.gtin);
      if (u?.besin case final b?) await store.saveUrun(widget.gtin, b);
      _goster(u?.ad ?? '', u?.besin);
    } catch (e) {
      debugPrint('Ürün aranamadı: $e');
      _internetYok = true;
      _goster('', null);
    }
  }

  void _goster(String ad, Besin? b) {
    if (!mounted) return;
    setState(() {
      _araniyor = false;
      _ad = ad;
      _besin = b;
      _gram = b?.porsiyon ?? 100;
      _malzeme = _m!.bulucu.bul(ad);
    });
  }

  Future<void> _gir() async {
    final store = StoreScope.of(context);
    final b = await besinGir(context, ad: _ad);
    if (b == null || !mounted) return;
    await store.saveUrun(widget.gtin, b);
    _goster(b.ad, b);
  }

  Future<void> _bitir(Future<void> Function() is_, String mesaj) async {
    final m = ScaffoldMessenger.of(context), n = Navigator.of(context);
    await is_();
    n.pop();
    m.showSnackBar(SnackBar(content: Text(mesaj)));
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final b = _besin;
    final birim = b?.sivi ?? false ? 'ml' : 'g';
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: _araniyor
            ? const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    _ad.isNotEmpty
                        ? _ad
                        : _internetYok
                            ? 'İnternete ulaşılamadı'
                            : 'Bu ürün kayıtlı değil',
                    style: MFText.title),
                Text(widget.gtin, style: MFText.muted),
                const SizedBox(height: 14),
                if (b == null) ...[
                  Text(
                      _internetYok
                          ? 'Bağlantıyı kontrol edip yeniden dene ya da değerleri paketin arkasından gir.'
                          : 'Paketin arkasındaki değerleri bir kez gir, sonraki okutmada tanırım.',
                      style: MFText.body),
                  const SizedBox(height: 16),
                  if (_internetYok)
                    TextButton.icon(
                        onPressed: () => _bul(store),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Yeniden dene')),
                  FilledButton(onPressed: _gir, child: const Text('Değerleri gir')),
                ] else ...[
                  StatStrip(stats: [
                    ('Kalori', '${(b.kcal * _gram / 100).round()} kcal'),
                    ('Protein', '${(b.protein * _gram / 100).round()} g'),
                    ('Karbonhidrat', '${(b.karb * _gram / 100).round()} g'),
                    ('Yağ', '${(b.yag * _gram / 100).round()} g'),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: Text('Ne kadar yedin?', style: MFText.body)),
                    GramSecici(
                        gram: _gram, birim: birim, onDegis: (g) => setState(() => _gram = g)),
                  ]),
                  const SizedBox(height: 14),
                  FilledButton(
                      onPressed: () => _bitir(
                          () => store.addMeal(MealEntry(b.ad, (b.kcal * _gram / 100).round(),
                              (b.protein * _gram / 100).round(), DateTime.now())),
                          'Güne eklendi.'),
                      child: const Text('Yedim, güne ekle')),
                ],
                const SizedBox(height: 6),
                Center(
                  child: TextButton.icon(
                    onPressed: () async {
                      final f = _malzeme ?? await malzemeSec(context, _m!);
                      if (f == null || !context.mounted) return;
                      await _bitir(
                          () => _m!.koy({f}), '${_m!.book.label(f)} dolabına eklendi.');
                    },
                    icon: const Icon(Icons.kitchen_rounded, size: 18),
                    label: Text(_malzeme == null
                        ? 'Dolaba ekle'
                        : 'Dolaba ${_m!.book.label(_malzeme!)} olarak ekle'),
                  ),
                ),
                if (b != null)
                  Center(
                      child: TextButton(
                          onPressed: _gir, child: const Text('Değerler yanlış, düzelt'))),
                Text('Ürün bilgileri Open Food Facts\'ten (ODbL) ya da senin girdiklerinden gelir.',
                    style: MFText.small),
              ]),
      ),
    );
  }
}
