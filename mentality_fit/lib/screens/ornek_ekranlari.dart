import 'package:material_ui/material_ui.dart';

import '../data/ornekler.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import 'compose_screen.dart';
import 'photo_viewer.dart';
import 'post_card.dart';

/// Örnek kişinin yuvarlağı.
class KisiAvatar extends StatelessWidget {
  final OrnekKisi kisi;
  final double size;
  const KisiAvatar(this.kisi, {super.key, required this.size});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: kisi.renk,
            shape: BoxShape.circle,
            border: MFColors.dark ? Border.all(color: MFDark.line) : null),
        child: Text(kisi.ad.characters.first,
            style: TextStyle(
                fontSize: size * .44, fontWeight: FontWeight.w900, color: MFColors.onAccent)),
      );
}

/// "Örnek" etiketi; dokununca ne olduğunu söyler ve örnekleri gizletir.
class OrnekEtiketi extends StatelessWidget {
  const OrnekEtiketi({super.key});

  static Future<void> acikla(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: MFColors.bg,
        showDragHandle: true,
        useSafeArea: true,
        builder: (c) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bunlar örnek', style: MFText.title),
                  const SizedBox(height: 8),
                  Text(
                      'Bu kişiler, paylaşımlar, yazışmalar ve sıralama gerçek değil. Medya dolunca '
                      'nasıl görüneceğini gösterir. Yazdıkların kimseye gitmez, bu telefonda durur.',
                      style: MFText.body),
                  const SizedBox(height: 18),
                  FilledButton(
                      onPressed: () {
                        StoreScope.of(context).setOrnekGoster(false);
                        Navigator.of(c).popUntil((r) => r.isFirst);
                      },
                      child: const Text('Örnekleri gizle')),
                  const SizedBox(height: 6),
                  Text('Profil sayfandan yeniden açabilirsin.', style: MFText.muted),
                ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          onTap: () => acikla(context),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 5),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
                border: Border.all(color: MFColors.line), borderRadius: BorderRadius.circular(12)),
            child: Text('Örnek', style: MFText.small),
          ),
        ),
      );
}

class _Eylemler extends StatelessWidget {
  final OrnekPaylasim p;
  final VoidCallback onReply;
  const _Eylemler(this.p, this.onReply);
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final on = store.ornekBegeni.contains(p.id);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      FeedAction(Icons.mode_comment_outlined, 'Yanıtla', onReply,
          count: p.yanitlar.length + (store.ornekYazi[p.id]?.length ?? 0)),
      FeedAction(
          Icons.repeat_rounded,
          'Bunun gibi paylaş',
          () => Navigator.of(context).push(MaterialPageRoute<bool>(
              builder: (_) => ComposeScreen(tag: p.post.tag, exercise: p.post.exercise))),
          count: p.alinti),
      FeedAction(on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          on ? 'Beğeniyi geri al' : 'Beğen', () => store.begenOrnek(p.id),
          count: p.begeni + (on ? 1 : 0), on: on),
      const SizedBox(width: 52),
    ]);
  }
}

/// Akıştaki örnek paylaşım.
class OrnekSatiri extends StatelessWidget {
  final OrnekPaylasim p;
  const OrnekSatiri(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final k = ornekKisiler[p.kisi]!;
    void ac() => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => OrnekPaylasimEkrani(p)));
    return FeedRow(
      onTap: ac,
      leading: KisiAvatar(k, size: 40),
      name: k.ad,
      detail: '${k.handle} · ${shortAge(p.at)}',
      trailing: const OrnekEtiketi(),
      children: [
        PostContent(
            post: p.post,
            onPhoto: (i) => showPhotos(context, postImages(context, p.post), i)),
        _Eylemler(p, ac),
      ],
    );
  }
}

/// Yazı kutusu ve gönder düğmesi.
class YaziCubugu extends StatefulWidget {
  final String ipucu;
  final ValueChanged<String> onGonder;
  const YaziCubugu({super.key, required this.ipucu, required this.onGonder});
  @override
  State<YaziCubugu> createState() => _YaziCubuguState();
}

class _YaziCubuguState extends State<YaziCubugu> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bos = _c.text.trim().isEmpty;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(border: Border(top: BorderSide(color: MFColors.line))),
      child: Row(children: [
        Expanded(
          child: TextField(
            controller: _c,
            minLines: 1,
            maxLines: 4,
            maxLength: 280,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration:
                InputDecoration(hintText: widget.ipucu, counterText: '', isDense: true),
          ),
        ),
        IconButton(
            tooltip: 'Gönder',
            onPressed: bos
                ? null
                : () {
                    widget.onGonder(_c.text.trim());
                    setState(_c.clear);
                  },
            icon: Icon(Icons.send_rounded, color: bos ? MFColors.textSoft : MFColors.bright)),
      ]),
    );
  }
}

/// Örnek paylaşım ve altındaki konuşma.
class OrnekPaylasimEkrani extends StatelessWidget {
  final OrnekPaylasim p;
  const OrnekPaylasimEkrani(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final k = ornekKisiler[p.kisi]!;
    return Scaffold(
      appBar: AppBar(
          backgroundColor: MFColors.bg,
          title: const Text('Paylaşım', style: TextStyle(fontWeight: FontWeight.w800))),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    KisiAvatar(k, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(k.ad,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        Text('${k.handle} · ${shortAge(p.at)}', style: MFText.muted),
                      ]),
                    ),
                    const OrnekEtiketi(),
                  ]),
                  const SizedBox(height: 12),
                  PostContent(
                      post: p.post,
                      textSize: 17,
                      onPhoto: (i) => showPhotos(context, postImages(context, p.post), i)),
                  _Eylemler(p, () {}),
                ]),
              ),
              Divider(height: 1, color: MFColors.line),
              for (final (kim, yazi) in p.yanitlar)
                FeedRow(
                  leading: KisiAvatar(ornekKisiler[kim]!, size: 36),
                  name: ornekKisiler[kim]!.ad,
                  detail: ornekKisiler[kim]!.handle,
                  children: [PostText(yazi, links: false), const SizedBox(height: 12)],
                ),
              for (final r in store.ornekYazi[p.id] ?? const [])
                FeedRow(
                  leading: const Avatar(size: 36),
                  name: store.profile.name,
                  detail: shortAge(r.at),
                  trailing: IconButton(
                      tooltip: 'Yanıtı sil',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => store.silOrnek(p.id, r),
                      icon: Icon(Icons.close_rounded, size: 18, color: MFColors.textSoft)),
                  children: [PostText(r.text, links: false), const SizedBox(height: 12)],
                ),
              const SizedBox(height: 20),
            ]),
          ),
          YaziCubugu(ipucu: 'Yanıtını yaz', onGonder: (t) => store.yazOrnek(p.id, t)),
        ]),
      ),
    );
  }
}

/// Mesajlar: örnek yazışmaların listesi.
class MesajlarEkrani extends StatelessWidget {
  const MesajlarEkrani({super.key});
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(
          backgroundColor: MFColors.bg,
          title: const Text('Mesajlar', style: TextStyle(fontWeight: FontWeight.w800)),
          actions: [
            if (store.ornekGoster)
              const Padding(
                  padding: EdgeInsets.only(right: 16), child: Center(child: OrnekEtiketi())),
          ]),
      body: !store.ornekGoster
          ? Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                  'Henüz mesajın yok. Mesajlaşma, Medya internete açıldığında burada olacak.',
                  style: MFText.body),
            )
          : ListView(children: [
              for (final e in ornekSohbetler.entries)
                _satir(context, ornekKisiler[e.key]!,
                    store.ornekYazi['k:${e.key}']?.lastOrNull?.text, e.value.last),
            ]),
    );
  }

  Widget _satir(BuildContext context, OrnekKisi k, String? benim, (bool, String) son) => InkWell(
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => SohbetEkrani(k))),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(children: [
            KisiAvatar(k, size: 50),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(k.ad, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(benim != null || !son.$1 ? 'Sen: ${benim ?? son.$2}' : son.$2,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: MFText.muted),
              ]),
            ),
          ]),
        ),
      );
}

/// Bir örnek kişiyle yazışma. Yazılanlar telefonda kalır, cevap gelmez.
class SohbetEkrani extends StatelessWidget {
  final OrnekKisi kisi;
  const SohbetEkrani(this.kisi, {super.key});

  Widget _balon(BuildContext context, bool ondan, String yazi) => Align(
        alignment: ondan ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
          decoration: BoxDecoration(
            color: ondan ? MFColors.surface : MFColors.accent,
            borderRadius: BorderRadius.circular(20).copyWith(
                bottomLeft: ondan ? const Radius.circular(5) : null,
                bottomRight: ondan ? null : const Radius.circular(5)),
          ),
          child: Text(yazi,
              style: TextStyle(
                  fontSize: 15.5,
                  height: 1.35,
                  color: ondan ? MFColors.text : MFColors.onAccent)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final yer = 'k:${kisi.id}';
    final mesajlar = [
      ...ornekSohbetler[kisi.id]!,
      for (final r in store.ornekYazi[yer] ?? const []) (false, r.text),
    ];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: MFColors.bg,
        titleSpacing: 0,
        title: Row(children: [
          KisiAvatar(kisi, size: 36),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(kisi.ad, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text(kisi.handle, style: MFText.small),
            ]),
          ),
        ]),
        actions: const [
          Padding(padding: EdgeInsets.only(right: 16), child: Center(child: OrnekEtiketi())),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView.builder(
              reverse: true,
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
              itemCount: mesajlar.length + 1,
              itemBuilder: (context, i) {
                if (i == mesajlar.length) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text('Örnek yazışma. Yazdıkların kimseye gitmez.',
                        textAlign: TextAlign.center, style: MFText.small),
                  );
                }
                final (ondan, yazi) = mesajlar[mesajlar.length - 1 - i];
                return _balon(context, ondan, yazi);
              },
            ),
          ),
          YaziCubugu(ipucu: 'Mesaj yaz', onGonder: (t) => store.yazOrnek(yer, t)),
        ]),
      ),
    );
  }
}
