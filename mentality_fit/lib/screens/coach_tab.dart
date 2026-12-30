import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/sohbet.dart';
import '../data/store.dart';
import '../koc/bilgiler.dart';
import '../koc/motor.dart';
import '../koc/oneri.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_animation.dart';
import 'haftalik_screen.dart';
import 'mode_sheet.dart';

/// AI Koç: telefonun içinde çalışan Bilge ile sohbet. Model inene kadar
/// (ya da telefon çalıştıramıyorsa) kayıtlardan hazır cevap verir.
class CoachTab extends StatefulWidget {
  final bool active;

  /// Testlerde hazır bir motor verilir.
  final KocMotoru? motor;
  const CoachTab({super.key, required this.active, this.motor});
  @override
  State<CoachTab> createState() => _CoachTabState();
}

class _CoachTabState extends State<CoachTab> with WidgetsBindingObserver {
  late final _motor = widget.motor ?? KocMotoru();
  final _text = TextEditingController();
  final _scroll = ScrollController();

  /// Yazılmakta olan cevap; null değilse gönder düğmesi "Durdur" olur.
  final _akan = ValueNotifier<String?>(null);

  static const _ornekler = [
    'En sevdiğim yemek ne?',
    'Bugün ne yesem hedefime uyar?',
    'Dolabımdakilerle ne yapabilirim?',
    'Bugün ne çalışayım?',
    'Dizim ağrıyor, bugün ne yapayım?',
    'Yere yatıp kalçamı kaldırdığım hareket hangisi?',
    'Kilom ve serilerim nasıl gidiyor?',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _motor.addListener(_yenile);
    if (widget.active) _motor.yenile();
  }

  @override
  void didUpdateWidget(CoachTab old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _motor.yenile();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.active) _motor.yenile();
  }

  void _yenile() => setState(() {});

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _motor.removeListener(_yenile);
    if (widget.motor == null) _motor.dispose();
    _text.dispose();
    _scroll.dispose();
    _akan.dispose();
    super.dispose();
  }

  Future<void> _gonder(AppStore store, String yazi) async {
    final soru = yazi.trim();
    if (soru.isEmpty || _akan.value != null) return;
    _text.clear();
    setState(() => _akan.value = '');
    if (_scroll.hasClients) _scroll.jumpTo(0);
    final sahip = store.ownerId;
    var bilge = _motor.durum == ModelDurumu.hazir;
    var cevap = '';
    var hareketler = const <String>[];
    try {
      if (aklindaTut(soru) && !store.coachNote.split('\n').contains(soru)) {
        await store.setCoachNote('${store.coachNote}\n$soru');
      }
      await store.addChat(KocMesaji(soru, benden: true));
      final oneri = oneriBul(soru, store);
      hareketler = oneri?.hareketler ?? const [];
      if (oneri != null && (oneri.agri.isNotEmpty || oneri.gecen.isNotEmpty)) {
        await store.agriYaz(var_: oneri.agri, gecen: oneri.gecen);
      }
      final bilgi = await KocBilgisi.topla(store);
      if (oneri != null && (oneri.kesin || !bilge)) {
        bilge = false;
        cevap = oneri.metin;
      } else if (bilge) {
        final aday = [for (final id in hareketler) exerciseById(id).name];
        await for (final t in _motor.sor(bilgi.yonergeIle(aday), store.chat)) {
          cevap = t;
          if (!mounted) return;
          _akan.value = t;
        }
      } else {
        cevap = hazirCevap(soru, bilgi);
      }
    } catch (e) {
      debugPrint('Koç cevap veremedi: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Koç cevap veremedi. Açık uygulamaları kapatıp yeniden dene.')));
      }
    }
    // Cevap yazılırken hesap değiştiyse başkasının sohbetine girmesin.
    if (cevap.isNotEmpty && store.ownerId == sahip) {
      await store.addChat(KocMesaji(cevap, benden: false, bilge: bilge, hareketler: hareketler));
    }
    if (mounted) setState(() => _akan.value = null);
  }

  Future<void> _bilgiler(AppStore store) async {
    final bilgi = await KocBilgisi.topla(store);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: MFColors.bg,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _BilgiSayfasi(store: store, bilgi: bilgi),
    );
  }

  Future<void> _menu(AppStore store, String is_) async {
    switch (is_) {
      case 'temizle':
        if (await confirm(context,
            title: 'Sohbet silinsin mi?',
            text: 'Yazdıkların ve koçun cevapları silinir. Kayıtların kalır.',
            action: 'Sil')) {
          await store.clearChat();
        }
      case 'sil':
        if (await confirm(context,
            title: 'Bilge telefondan silinsin mi?',
            text: 'Yaklaşık 4,2 GB yer açılır. Yeniden kullanmak için tekrar indirmen gerekir.',
            action: 'Sil')) {
          await _motor.sil();
        }
      case 'lisans':
        await _motor.lisansiAc();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final hazir = _motor.durum == ModelDurumu.hazir;
    final notlar = store.coachNote.split('\n');
    final mesajlar = store.chat.reversed.toList();
    return SafeArea(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
          child: Row(children: [
            Expanded(child: Text('MF Koç', style: MFText.title)),
            IconButton(
                tooltip: 'Haftalık liste',
                onPressed: () => haftalikListeyiAc(context),
                icon: const Icon(Icons.event_note_rounded)),
            IconButton(
                tooltip: 'Koç neleri biliyor?',
                onPressed: () => _bilgiler(store),
                icon: const Icon(Icons.account_circle_rounded)),
            PopupMenuButton<String>(
              tooltip: 'Diğer',
              color: MFColors.surface,
              enabled: _akan.value == null,
              onSelected: (v) => _menu(store, v),
              itemBuilder: (_) => [
                if (mesajlar.isNotEmpty)
                  const PopupMenuItem(value: 'temizle', child: Text('Sohbeti sil')),
                if (hazir)
                  const PopupMenuItem(value: 'sil', child: Text('Bilge\'yi telefondan sil')),
                const PopupMenuItem(value: 'lisans', child: Text('Bilge lisansı')),
              ],
            ),
          ]),
        ),
        Expanded(
          // Az mesaj varken yukarıdan başlar, dolunca son mesajda durur.
          child: Align(
            alignment: Alignment.topCenter,
            child: ListView(
            controller: _scroll,
            reverse: true,
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            children: [
              ValueListenableBuilder(
                valueListenable: _akan,
                builder: (_, akan, _) => akan == null
                    ? const SizedBox.shrink()
                    : _Balon(akan.isEmpty ? 'Düşünüyor…' : akan, benden: false),
              ),
              if (_akan.value == null && mesajlar.isEmpty) _ornekListesi(store),
              for (final m in mesajlar)
                _Balon(m.metin,
                    benden: m.benden,
                    hareketler: m.hareketler,
                    alt: m.benden
                        ? (notlar.contains(m.metin) ? 'Koç bunu aklında tutuyor' : null)
                        : m.bilge
                            ? 'Yapay zeka yazdı, yanlış olabilir'
                            : 'Kayıtlarından hazır cevap'),
              if (!hazir && _motor.durum != ModelDurumu.bilinmiyor)
                _ModelKarti(motor: _motor),
            ],
          ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: TextField(
                controller: _text,
                minLines: 1,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (v) => _gonder(store, v),
                decoration: const InputDecoration(hintText: 'Koçuna yaz', counterText: ''),
              ),
            ),
            const SizedBox(width: 8),
            _akan.value == null
                ? IconButton.filled(
                    tooltip: 'Gönder',
                    style: IconButton.styleFrom(
                        minimumSize: const Size.square(52),
                        backgroundColor: MFColors.accent,
                        foregroundColor: MFColors.onAccent),
                    onPressed: () => _gonder(store, _text.text),
                    icon: const Icon(Icons.arrow_upward_rounded))
                : IconButton.filled(
                    tooltip: 'Durdur',
                    style: IconButton.styleFrom(
                        minimumSize: const Size.square(52),
                        backgroundColor: MFColors.tile,
                        foregroundColor: MFColors.text),
                    onPressed: _motor.durdur,
                    icon: const Icon(Icons.stop_rounded)),
          ]),
        ),
        InkWell(
          onTap: _motor.lisansiAc,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: Text('Bilge ile geliştirilmiştir · Lisans',
                style: MFText.small.copyWith(decoration: TextDecoration.underline)),
          ),
        ),
      ]),
    );
  }

  Widget _ornekListesi(AppStore store) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Şunları sorabilirsin', style: MFText.heading),
          const SizedBox(height: 8),
          for (final o in _ornekler)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ActionChip(
                label: Text(o),
                onPressed: () => _gonder(store, o),
                backgroundColor: MFColors.surface,
                side: BorderSide.none,
                labelStyle: TextStyle(fontWeight: FontWeight.w700, color: MFColors.text),
              ),
            ),
        ]),
      );
}

class _Balon extends StatelessWidget {
  final String metin;
  final bool benden;
  final String? alt;
  final List<String> hareketler;
  const _Balon(this.metin, {required this.benden, this.alt, this.hareketler = const []});

  @override
  Widget build(BuildContext context) => Align(
        alignment: benden ? Alignment.centerRight : Alignment.centerLeft,
        child: Padding(
          padding: EdgeInsets.fromLTRB(benden ? 40 : 0, 6, benden ? 0 : 24, 6),
          child: Column(
              crossAxisAlignment:
                  benden ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                      color: benden ? MFColors.accent : MFColors.surface,
                      borderRadius: BorderRadius.circular(20)),
                  child: SelectableText(metin,
                      style: MFText.body.copyWith(
                          fontSize: 16, color: benden ? MFColors.onAccent : MFColors.text)),
                ),
                for (final (i, id) in hareketler.indexed) _HareketDugmesi(exerciseById(id), ilk: i == 0),
                if (alt != null)
                  Padding(
                      padding: const EdgeInsets.only(left: 6, top: 4),
                      child: Text(alt!, style: MFText.small)),
              ]),
        ),
      );
}

/// Koçun önerdiği hareketi açan düğme; ilki öne çıkar.
class _HareketDugmesi extends StatelessWidget {
  final Exercise hareket;
  final bool ilk;
  const _HareketDugmesi(this.hareket, {required this.ilk});

  @override
  Widget build(BuildContext context) {
    final renk = ilk ? MFColors.onAccent : MFColors.text;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: ilk ? MFColors.accent : MFColors.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openExercise(context, hareket),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                    color: MFColors.tile, borderRadius: BorderRadius.circular(14)),
                child: ExerciseAnimation(exerciseId: hareket.id, playing: false),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (ilk)
                    Text('Bence bunu yap',
                        style: TextStyle(color: renk, fontSize: 13, fontWeight: FontWeight.w700)),
                  Text(hareket.name,
                      style: TextStyle(color: renk, fontSize: 16, fontWeight: FontWeight.w900)),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: renk),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Modelin indirilmesi, ilerlemesi ya da neden çalışmadığı.
class _ModelKarti extends StatelessWidget {
  final KocMotoru motor;
  const _ModelKarti({required this.motor});

  static String _gb(int b) => (b / 1e9).toStringAsFixed(1).replaceAll('.', ',');

  @override
  Widget build(BuildContext context) {
    final m = motor;
    final (baslik, aciklama) = switch (m.durum) {
      ModelDurumu.uygunDegil => (
          'Bilge bu telefonda çalışmıyor',
          'Bilge en az 8 GB bellekli bir Android telefon istiyor. Koç burada kayıtlarından hazır cevap verir.'
        ),
      ModelDurumu.iniyor => (
          'Bilge iniyor',
          m.toplam > 0 ? '${_gb(m.inen)} / ${_gb(m.toplam)} GB. Uygulamadan çıksan da iner.' : 'Başlıyor. Uygulamadan çıksan da iner.'
        ),
      ModelDurumu.bekliyor => (
          'İndirme bekliyor',
          'Wi-Fi bağlanınca kaldığı yerden sürer.'
        ),
      ModelDurumu.denetleniyor => ('Dosya denetleniyor', 'Bir dakika kadar sürebilir.'),
      _ => (
          'Bilge\'yi telefonuna indir',
          'TÜBİTAK\'ın yerli yapay zeka modeli telefonunun içinde çalışır, yazdıkların dışarı çıkmaz. Bir kez Wi-Fi ile iner: yaklaşık 4,2 GB. O zamana kadar koç kayıtlarından hazır cevap verir.'
        ),
    };
    final suruyor = m.durum == ModelDurumu.iniyor || m.durum == ModelDurumu.bekliyor;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: MFCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(baslik, style: MFText.heading),
          const SizedBox(height: 6),
          Text(aciklama, style: MFText.muted),
          if (m.hata != null) ...[
            const SizedBox(height: 8),
            Text(m.hata!,
                style: MFText.body.copyWith(
                    color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.w700)),
          ],
          if (suruyor || m.durum == ModelDurumu.denetleniyor) ...[
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: suruyor && m.toplam > 0 ? m.inen / m.toplam : null,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: MFColors.bright,
              backgroundColor: MFColors.tile,
            ),
          ],
          if (suruyor)
            TextButton(onPressed: m.vazgec, child: const Text('İndirmeyi iptal et')),
          if (m.durum == ModelDurumu.yok) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
                onPressed: m.indir,
                icon: const Icon(Icons.download_rounded),
                label: const Text('İndir')),
          ],
        ]),
      ),
    );
  }
}

/// Koçun kullandığı bütün kayıtlar ve elle eklenen bilgiler.
class _BilgiSayfasi extends StatefulWidget {
  final AppStore store;
  final KocBilgisi bilgi;
  const _BilgiSayfasi({required this.store, required this.bilgi});
  @override
  State<_BilgiSayfasi> createState() => _BilgiSayfasiState();
}

class _BilgiSayfasiState extends State<_BilgiSayfasi> {
  late final _not = TextEditingController(text: widget.store.coachNote);

  @override
  void dispose() {
    _not.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
        shrinkWrap: true,
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        children: [
          Text('Koç neleri biliyor?', style: MFText.title),
          const SizedBox(height: 6),
          Text('Cevap verirken yalnızca bunları kullanır. Hepsi bu telefonda durur.',
              style: MFText.muted),
          const SizedBox(height: 16),
          Text('Senin söylediklerin', style: MFText.heading),
          const SizedBox(height: 8),
          TextField(
            controller: _not,
            minLines: 2,
            maxLines: 5,
            maxLength: 400,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
                hintText: 'Örneğin: En sevdiğim yemek mantı. Fıstığa alerjim var.'),
          ),
          FilledButton(
            onPressed: () {
              widget.store.setCoachNote(_not.text);
              Navigator.pop(context);
            },
            child: const Text('Kaydet'),
          ),
          const SizedBox(height: 20),
          for (final (ad, deger) in widget.bilgi.satirlar)
            if (ad != 'Kendi söyledikleri')
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(ad, style: MFText.small),
                  Text(deger, style: MFText.body),
                ]),
              ),
        ],
      );
}
