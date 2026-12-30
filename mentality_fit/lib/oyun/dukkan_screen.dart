import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'esya.dart';
import 'pet_view.dart';

/// Savaşta kazanılan altınla ejderhaya eşya alınan yer.
class DukkanScreen extends StatelessWidget {
  const DukkanScreen({super.key});

  Future<void> _al(BuildContext context, AppStore store, Esya e) async {
    final evet = await confirm(
      context,
      title: '${e.ad} alınsın mı?',
      text: '${e.fiyat} altın harcanır, ${store.arenaCoins - e.fiyat} altın kalır.',
      action: 'Satın al',
      stay: 'Vazgeç',
    );
    if (evet) await store.esyaAl(e);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dükkan'),
        backgroundColor: MFColors.bg,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text('${store.arenaCoins} altın', style: MFText.title),
            const SizedBox(height: 4),
            Text('Altın savaşlardan gelir. Gerçek para kullanılmaz.', style: MFText.muted),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: SizedBox(
                height: 200,
                child: Stack(fit: StackFit.expand, children: [
                  Image.asset('assets/oyun/arena.png',
                      fit: BoxFit.cover, alignment: const Alignment(0, 0.35), cacheWidth: 1080),
                  PetView(look: PetLook(store.takilan)),
                ]),
              ),
            ),
            for (final tur in EsyaTuru.values) ...[
              const SizedBox(height: 24),
              Text(tur.baslik, style: MFText.heading),
              for (final e in esyalar.where((e) => e.tur == tur)) ...[
                const SizedBox(height: 10),
                _EsyaKarti(esya: e, store: store, onAl: () => _al(context, store, e)),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _EsyaKarti extends StatelessWidget {
  const _EsyaKarti({required this.esya, required this.store, required this.onAl});

  final Esya esya;
  final AppStore store;
  final VoidCallback onAl;

  @override
  Widget build(BuildContext context) {
    final tekMaclik = esya.tur == EsyaTuru.iksir;
    final adet = store.arenaIksir[esya.id] ?? 0;
    final alindi = !tekMaclik && store.arenaOwned.contains(esya.id);
    final takili = store.takilan.contains(esya);
    // Temanın düğmeleri satırı boydan boya kaplar; burada kendi boyunda kalmalı.
    const dar = Size(0, 44);
    final eksik = esya.fiyat - store.arenaCoins;
    return MFCard(
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: MFColors.tile, borderRadius: BorderRadius.circular(16)),
            child: ExcludeSemantics(
              child: tekMaclik
                  ? Icon(Icons.science_rounded, size: 40, color: esya.kuvvet > 0
                      ? MFColors.bright
                      : esya.enerji > 0 ? const Color(0xFFE09A00) : const Color(0xFF2C7FC4))
                  : PetView(look: PetLook([esya])),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(esya.ad, style: MFText.heading),
                Text(esya.etki, style: MFText.muted),
                if (adet > 0)
                  Text('$adet tane var, sıradaki maçta kullanılır',
                      style: MFText.small)
                else if (!alindi && eksik > 0)
                  Text('$eksik altın eksik', style: MFText.small),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (alindi)
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: dar),
              onPressed: () => store.esyaTak(esya),
              child: Text(takili ? 'Çıkar' : 'Tak'),
            )
          else
            FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: dar, padding: const EdgeInsets.symmetric(horizontal: 14)),
              onPressed: eksik > 0 ? null : onAl,
              child: Text('${esya.fiyat} altın'),
            ),
        ],
      ),
    );
  }
}
