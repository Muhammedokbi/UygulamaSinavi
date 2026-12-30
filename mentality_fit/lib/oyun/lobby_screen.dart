import 'dart:async';
import 'dart:math' as math;

import 'package:arena_core/arena_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../kopru/spor_oyun.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'battle_screen.dart';
import 'dukkan_screen.dart';
import 'esya.dart';
import 'local_arena.dart';
import 'pet_view.dart';

/// Oyun bölümü: My Fit Arena'nın lobisi.
class LobbyScreen extends StatefulWidget {
  final bool active;
  const LobbyScreen({super.key, required this.active});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final LocalArena _connection = LocalArena();
  late final StreamSubscription<ServerMessage> _subscription;
  String _status = _ready;
  bool _searching = false;

  /// Son bakıştan bu yana kazanılanlar: kuvvet, enerji, dayanıklılık, seviye.
  List<int> _gelisme = const [0, 0, 0, 0];

  static const _ready = 'Savaşa hazır';

  @override
  void initState() {
    super.initState();
    _subscription = _connection.messages.listen(_onMessage);
    if (widget.active) _gelismeyeBak();
  }

  void _gelismeyeBak() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final store = StoreScope.of(context);
    final p = petOf(store);
    final now = [p.strength, p.energy, p.endurance, p.level];
    final old = store.arenaSeen;
    setState(() => _gelisme = [
      for (final (i, v) in now.indexed) old == null ? 0 : math.max(0, v - old[i]),
    ]);
    unawaited(store.ejderhaGoruldu(now));
  });

  @override
  void didUpdateWidget(LobbyScreen old) {
    super.didUpdateWidget(old);
    // Başka bölüme geçince arama durur; maç habersiz açılmasın.
    if (!widget.active && _searching) _cancel();
    if (widget.active && !old.active) _gelismeyeBak();
  }

  void _onMessage(ServerMessage message) {
    switch (message.type) {
      case 'queued':
        setState(() => _status = 'Rakip aranıyor...');
        break;
      case 'matched':
        setState(() {
          _searching = false;
          _status = _ready;
        });
        _openBattle();
        break;
    }
  }

  void _openShop() {
    if (_searching) setState(_cancel);
    Navigator.of(context, rootNavigator: true)
        .push(MaterialPageRoute<void>(builder: (_) => const DukkanScreen()));
  }

  void _openBattle() {
    final store = StoreScope.of(context);
    final look = PetLook(store.takilan);
    unawaited(store.iksirKullan());
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => BattleScreen(connection: _connection, playerId: LocalArena.playerId, look: look),
      ),
    );
  }

  void _cancel() {
    _connection.leaveQueue();
    _searching = false;
    _status = _ready;
  }

  void _toggleSearch(PetStats pet, PetStats esyasiz) {
    if (_searching) {
      setState(_cancel);
    } else {
      setState(() => _searching = true);
      _connection.joinQueue(pet, rivalBase: rakipTabani(esyasiz, pet));
    }
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    _connection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final esyasiz = petOf(store);
    final pet = kusan(esyasiz, [...store.takilan, ...store.iksirler]);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight - 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('My Fit Arena', style: MFText.title),
                    const SizedBox(height: 4),
                    Text(
                      '${store.arenaWins} galibiyet, ${store.arenaCoins} altın, ${store.arenaXp} XP',
                      style: MFText.muted,
                    ),
                    const SizedBox(height: 14),
                    _DukkanKarti(altin: store.arenaCoins, onTap: _openShop),
                    const SizedBox(height: 14),
                    _PetArt(look: PetLook(store.takilan), boy: evreOf(pet.level).boy),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => _toggleSearch(pet, esyasiz),
                      child: Text(_searching ? 'Aramayı iptal et' : 'Savaş bul'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                        _searching
                            ? _status
                            : 'Rakip bazen zayıf, bazen çok güçlü gelir. Güçlüyü yenmek daha çok altın getirir.',
                        textAlign: TextAlign.center,
                        style: MFText.muted),
                    const SizedBox(height: 14),
                    _PetCard(pet: pet, gelisme: _gelisme, ilerleme: store.levelProgress),
                    const SizedBox(height: 10),
                    Text(
                      'Her set, yemek, su hedefi ve antrenman günü ejderhanı kalıcı olarak geliştirir.',
                      style: MFText.muted,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dükkanın girişi: oyun ekranının en üstünde, ilk bakışta görünür.
class _DukkanKarti extends StatelessWidget {
  const _DukkanKarti({required this.altin, required this.onTap});

  final int altin;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: MFColors.accent,
    borderRadius: BorderRadius.circular(22),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
        child: Row(
          children: [
            const Icon(Icons.storefront_rounded, color: MFColors.onAccent, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dükkan', style: MFText.heading.copyWith(color: MFColors.onAccent)),
                  Text('$altin altının var, ${esyalar.length} eşya seni bekliyor',
                      style: MFText.muted.copyWith(color: MFColors.onAccent)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: MFColors.onAccent),
          ],
        ),
      ),
    ),
  );
}

/// Oyuncunun ejderhası, oyunun kendi arenasının önünde.
class _PetArt extends StatelessWidget {
  const _PetArt({required this.look, required this.boy});

  final PetLook look;
  final double boy;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 230,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/oyun/arena.png',
              fit: BoxFit.cover,
              alignment: const Alignment(0, 0.35),
              cacheWidth: 1080,
            ),
            PetView(look: look, boy: boy),
          ],
        ),
      ),
    ),
  );
}

class _PetCard extends StatelessWidget {
  const _PetCard({required this.pet, required this.gelisme, required this.ilerleme});

  final PetStats pet;
  final List<int> gelisme;
  final double ilerleme;

  @override
  Widget build(BuildContext context) {
    final sonraki = sonrakiEvre(pet.level);
    return MFCard(
      child: Column(
        children: [
          Text('${evreOf(pet.level).ad}, Seviye ${pet.level}', style: MFText.heading),
          if (gelisme[3] > 0) ...[
            const SizedBox(height: 4),
            Text('Ejderhan seviye atladı!',
                style: MFText.body.copyWith(fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 10),
          LinearProgressIndicator(
            value: ilerleme,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            color: MFColors.accent,
            backgroundColor: MFColors.line,
            semanticsLabel: 'Sonraki seviyeye ilerleme',
          ),
          const SizedBox(height: 6),
          Text(
            sonraki == null
                ? 'Ejderhan en büyük halinde.'
                : 'Seviye ${sonraki.seviye} olunca büyür: ${sonraki.ad}',
            textAlign: TextAlign.center,
            style: MFText.small,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatChip(label: 'Kuvvet', value: pet.strength, artis: gelisme[0]),
              _StatChip(label: 'Enerji', value: pet.energy, artis: gelisme[1]),
              _StatChip(label: 'Dayanıklılık', value: pet.endurance, artis: gelisme[2]),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value, required this.artis});

  final String label;
  final int value, artis;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('$value', style: MFText.title),
      Text(label, style: MFText.small),
      if (artis > 0)
        Text('+$artis yeni', style: MFText.small.copyWith(fontWeight: FontWeight.w800)),
    ],
  );
}
