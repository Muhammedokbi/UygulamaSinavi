import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../kopru/mutfak.dart';
import '../tarif_kutusu/models.dart' show Recipe;
import '../theme.dart';
import 'besin.dart';
import 'parcalar.dart';
import 'tanima.dart';

/// Buzdolabı fotoğraflarındaki malzemeleri bulur, onaylananları Yemek
/// bölümündeki dolaba koyar ve yapılabilecek tarifleri gösterir.
class DolapEkrani extends StatefulWidget {
  const DolapEkrani({super.key});
  @override
  State<DolapEkrani> createState() => _DolapEkraniState();
}

class _DolapEkraniState extends State<DolapEkrani> {
  Mutfak? _m;
  final _fotolar = <String>[];
  final _bulunan = <String, bool>{}; // malzeme -> seçili mi
  Set<String> _vardi = {};
  List<(Recipe, List<String>)>? _tarifler;
  bool _bakiyor = false;
  bool _okunamadi = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_m == null) {
      Mutfak.ac(StoreScope.of(context)).then((m) async {
        final d = await m.dolap();
        if (mounted) {
          setState(() {
            _m = m;
            _vardi = d;
          });
        }
      });
    }
  }

  Future<void> _cek() async {
    final yollar = await taramaFotosu(context, cok: true);
    if (yollar.isEmpty || !mounted) return;
    setState(() {
      _bakiyor = true;
      _okunamadi = false;
      _tarifler = null;
    });
    for (final y in yollar) {
      setState(() => _fotolar.add(y));
      final adlar = <String>{};
      try {
        adlar.addAll([for (final a in raftan(await Tanima.tabak(y))) ?_m!.bulucu.bul(a)]);
        adlar.addAll(_m!.bulucu.hepsi(await Tanima.yazi(y)));
      } catch (e) {
        debugPrint('Raf okunamadı: $e');
        _okunamadi = true;
      }
      if (!mounted) return;
      setState(() {
        for (final a in adlar) {
          _bulunan.putIfAbsent(a, () => true);
        }
      });
    }
    setState(() => _bakiyor = false);
  }

  Future<void> _koy() async {
    final sec = {for (final e in _bulunan.entries) if (e.value) e.key};
    await _m!.koy(sec);
    final t = await _m!.tarifler();
    if (mounted) {
      setState(() {
        _vardi = {..._vardi, ...sec};
        _tarifler = t;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _m;
    final secili = _bulunan.values.where((v) => v).length;
    final t = _tarifler;
    return Scaffold(
      appBar: kameraBasligi('Buzdolabı'),
      body: SafeArea(
        child: m == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                if (_fotolar.isEmpty) ...[
                  const Icon(Icons.kitchen_rounded, size: 56, color: MFColors.bright),
                  const SizedBox(height: 14),
                  Text('Dolabın kapağını aç, rafları çek', style: MFText.title),
                  const SizedBox(height: 8),
                  Text(
                      'Her rafı ayrı ve yakından çekersen daha çok şey bulurum. Sebze ve meyveyi '
                      'görüntüsünden, paketleri üstündeki yazıdan tanırım.',
                      style: MFText.body),
                  const SizedBox(height: 20),
                ] else ...[
                  SizedBox(
                    height: 150,
                    child: ListView(scrollDirection: Axis.horizontal, children: [
                      for (final (i, y) in _fotolar.indexed)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: SizedBox(
                              width: 130,
                              child: TaramaFotosu(y,
                                  boy: 150,
                                  isleniyor: _bakiyor && i == _fotolar.length - 1)),
                        ),
                    ]),
                  ),
                  const SizedBox(height: 18),
                ],
                if (_bulunan.isNotEmpty) ...[
                  Text('Bulduklarım', style: MFText.heading),
                  Text('Yanlış olana dokunup çıkar.', style: MFText.muted),
                  const SizedBox(height: 8),
                ] else if (_fotolar.isNotEmpty && !_bakiyor)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                        _okunamadi
                            ? 'Fotoğraf okunamadı. Malzemeleri elle ekleyebilirsin.'
                            : 'Tanıdığım bir malzeme bulamadım. Daha yakından çek ya da elle ekle.',
                        style: MFText.body),
                  ),
                Wrap(spacing: 8, children: [
                  for (final e in _bulunan.entries)
                    FilterChip(
                      label: Text(
                          '${m.book.label(e.key)}${_vardi.contains(e.key) && t == null ? ', dolapta var' : ''}'),
                      selected: e.value,
                      onSelected: (on) => setState(() {
                        _bulunan[e.key] = on;
                        _tarifler = null;
                      }),
                      shape: const StadiumBorder(),
                      selectedColor: MFColors.text,
                      backgroundColor: MFColors.bg,
                      checkmarkColor: MFColors.bg,
                      side: BorderSide(color: MFColors.line),
                      labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: e.value ? MFColors.bg : MFColors.text),
                    ),
                  if (_fotolar.isNotEmpty)
                    ActionChip(
                      avatar: const Icon(Icons.add_rounded, size: 18, color: MFColors.bright),
                      label: const Text('Malzeme ekle'),
                      shape: const StadiumBorder(),
                      backgroundColor: MFColors.bg,
                      side: BorderSide(color: MFColors.line),
                      onPressed: () async {
                        final f = await malzemeSec(context, m);
                        if (f != null && mounted) {
                          setState(() {
                            _bulunan[f] = true;
                            _tarifler = null;
                          });
                        }
                      },
                    ),
                ]),
                const SizedBox(height: 18),
                if (t == null && secili > 0)
                  FilledButton(
                      onPressed: _bakiyor ? null : _koy,
                      child: Text('$secili malzemeyi dolaba ekle')),
                if (t == null && secili == 0)
                  FilledButton.icon(
                      onPressed: _bakiyor ? null : _cek,
                      icon: const Icon(Icons.photo_camera_rounded),
                      label: Text(_fotolar.isEmpty ? 'Rafları çek' : 'Yeniden çek'))
                else
                  Center(
                    child: TextButton.icon(
                        onPressed: _bakiyor ? null : _cek,
                        icon: const Icon(Icons.add_a_photo_rounded),
                        label: const Text('Bir raf daha çek')),
                  ),
                if (t != null) ...[
                  const SizedBox(height: 10),
                  Text('Dolaba eklendi. Bunları yapabilirsin', style: MFText.heading),
                  const SizedBox(height: 6),
                  if (t.isEmpty)
                    Text('Bu malzemelerle eşleşen tarif çıkmadı.', style: MFText.body)
                  else
                    TarifListesi(t),
                ],
              ]),
      ),
    );
  }
}
