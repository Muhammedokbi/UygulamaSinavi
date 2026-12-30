import 'dart:async';

import 'package:arena_core/arena_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../kopru/spor_oyun.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'battle_screen.dart';
import 'local_arena.dart';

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

  static const _ready = 'Savaşa hazır';

  @override
  void initState() {
    super.initState();
    _subscription = _connection.messages.listen(_onMessage);
  }

  @override
  void didUpdateWidget(LobbyScreen old) {
    super.didUpdateWidget(old);
    // Başka bölüme geçince arama durur; maç habersiz açılmasın.
    if (!widget.active && _searching) _cancel();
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

  void _openBattle() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => BattleScreen(connection: _connection, playerId: LocalArena.playerId),
      ),
    );
  }

  void _cancel() {
    _connection.leaveQueue();
    _searching = false;
    _status = _ready;
  }

  void _toggleSearch(PetStats pet) {
    if (_searching) {
      setState(_cancel);
    } else {
      setState(() => _searching = true);
      _connection.joinQueue(pet);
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
    final pet = petOf(store);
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
                    const SizedBox(height: 16),
                    const _PetArt(),
                    const SizedBox(height: 16),
                    _PetCard(pet: pet),
                    const SizedBox(height: 10),
                    Text(
                      'Set, su, yemek ve seri kayıtların ejderhanı güçlendirir.',
                      style: MFText.muted,
                    ),
                  ],
                ),
                Column(
                  children: [
                    const SizedBox(height: 20),
                    Text(_status, textAlign: TextAlign.center, style: MFText.body),
                    const SizedBox(height: 10),
                    FilledButton(
                      onPressed: () => _toggleSearch(pet),
                      child: Text(_searching ? 'Aramayı iptal et' : 'Savaş bul'),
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

/// Oyuncunun ejderhası, oyunun kendi arenasının önünde.
class _PetArt extends StatelessWidget {
  const _PetArt();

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
            for (final layer in ['base', 'armor', 'helmet'])
              Image.asset('assets/oyun/ice_$layer.png'),
          ],
        ),
      ),
    ),
  );
}

class _PetCard extends StatelessWidget {
  const _PetCard({required this.pet});

  final PetStats pet;

  @override
  Widget build(BuildContext context) {
    return MFCard(
      child: Column(
        children: [
          Text('Ejderhan, Seviye ${pet.level}', style: MFText.heading),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _StatChip(label: 'Kuvvet', value: pet.strength),
              _StatChip(label: 'Enerji', value: pet.energy),
              _StatChip(label: 'Dayanıklılık', value: pet.endurance),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('$value', style: MFText.title),
      Text(label, style: MFText.small),
    ],
  );
}
