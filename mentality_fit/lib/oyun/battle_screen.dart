import 'dart:async';

import 'package:arena_core/arena_core.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../screens/compose_screen.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'battle_game.dart';
import 'dukkan_screen.dart';
import 'local_arena.dart';
import 'pet_view.dart';

class BattleScreen extends StatefulWidget {
  const BattleScreen({super.key, required this.connection, required this.playerId, this.look = const PetLook()});

  final LocalArena connection;
  final String playerId;
  final PetLook look;

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen> with WidgetsBindingObserver {
  late final BattleGame _game = BattleGame(localPlayerId: widget.playerId, look: widget.look);
  StreamSubscription<ServerMessage>? _subscription;
  BattleSnapshot? _snapshot;
  MatchRewards? _rewards;
  String? _winnerId;
  String? _notice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscription = widget.connection.messages.listen(_onMessage);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      state == AppLifecycleState.resumed ? widget.connection.resume() : widget.connection.pause();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.connection.leaveBattle();
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  void _onMessage(ServerMessage message) {
    switch (message.type) {
      case 'state':
        final snapshot = BattleSnapshot.fromJson(message.data['state'] as Map<String, dynamic>);
        _game.applySnapshot(snapshot);
        final events = message.data['events'] as List<dynamic>? ?? const [];
        for (final event in events) {
          _handleEvent(event as Map<String, dynamic>);
        }
        if (mounted) setState(() => _snapshot = snapshot);
        break;
      case 'ability_rejected':
        if (mounted) {
          setState(() => _notice = _reasonText(message.data['reason'] as String?));
        }
        break;
      case 'ended':
        final rewards = message.data['rewards'];
        if (mounted && rewards is Map<String, dynamic>) {
          final earned = MatchRewards.fromJson(rewards);
          unawaited(
            StoreScope.of(context)
                .addArenaResult(won: earned.outcome == 'win', coins: earned.coins, xp: earned.xp),
          );
          setState(() {
            _winnerId = message.data['winnerId'] as String?;
            _rewards = earned;
          });
        }
        break;
    }
  }

  void _handleEvent(Map<String, dynamic> event) {
    switch (event['type']) {
      case 'hit':
        _game.onHit(
          event['attackerId'] as String,
          event['targetId'] as String,
          damage: ((event['damage'] as num?) ?? 0).toDouble(),
          blocked: ((event['absorbed'] as num?) ?? 0) > 0,
        );
        break;
      case 'shield':
        _game.onShield(event['targetId'] as String);
        break;
    }
  }

  String _reasonText(String? reason) => switch (reason) {
    'onCooldown' => 'Yetenek doluyor',
    'notEnoughEnergy' => 'Enerji yetmiyor',
    'fighterDown' => 'Ejderhan yenildi',
    'battleOver' => 'Maç bitti',
    _ => 'Şu an yapılamaz',
  };

  void _useAbility(String abilityId) {
    if (_rewards != null) return;
    widget.connection.useAbility(abilityId);
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    final store = StoreScope.of(context);
    return PopScope(
      canPop: _rewards != null,
      onPopInvokedWithResult: (done, _) async {
        if (done) return;
        final nav = Navigator.of(context);
        widget.connection.pause();
        final leave = await confirm(
          context,
          title: 'Maçtan çıkılsın mı?',
          text: 'Maç yarıda kalır, altın ve XP kazanılmaz.',
          action: 'Çık',
          stay: 'Devam et',
        );
        if (!mounted) return;
        leave ? nav.pop() : widget.connection.resume();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0717),
        // Savaş sahnesi iki temada da koyu; yazılar açık renk kalır.
        body: DefaultTextStyle.merge(
          style: const TextStyle(color: MFDark.text),
          child: Stack(
            children: [
              Positioned.fill(child: GameWidget(game: _game)),
              if (snapshot != null) ...[
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: _Hud(snapshot: snapshot, playerId: widget.playerId, rakip: widget.connection.rakip),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 16,
                  child: SafeArea(
                    top: false,
                    child: _AbilityBar(
                      snapshot: snapshot,
                      playerId: widget.playerId,
                      notice: _notice,
                      onUse: _useAbility,
                    ),
                  ),
                ),
              ],
              if (_rewards != null)
                _ResultOverlay(
                  won: _winnerId == widget.playerId,
                  draw: _winnerId == null,
                  rewards: _rewards!,
                  rakip: widget.connection.rakip,
                  onShare: () => shareToMedia(
                    context,
                    tag: 'oyun',
                    text: _winnerId == widget.playerId
                        ? 'My Fit Arena\'da kazandım.'
                        : 'My Fit Arena\'da bir maç oynadım.',
                    stats: [
                      ('Arena galibiyeti', '${store.arenaWins}'),
                      ('Ejderha seviyesi', '${store.level}'),
                      ('Antrenman serisi', '${store.streak} gün'),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  const _Hud({required this.snapshot, required this.playerId, required this.rakip});

  final RakipTuru rakip;

  final BattleSnapshot snapshot;
  final String playerId;

  @override
  Widget build(BuildContext context) {
    final me = snapshot.fighter(playerId);
    final foe = snapshot.opponent(playerId);
    final seconds = snapshot.timeLeft.ceil();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: _FighterBars(label: 'Sen', fighter: me, color: const Color(0xFF3FD0C9)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
              style: MFText.heading.copyWith(color: MFDark.text),
            ),
          ),
          Expanded(
            child: _FighterBars(label: rakip.ad, fighter: foe, color: const Color(0xFFFF5C7A)),
          ),
        ],
      ),
    );
  }
}

class _FighterBars extends StatelessWidget {
  const _FighterBars({required this.label, required this.fighter, required this.color});

  final String label;
  final FighterSnapshot fighter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final health = (fighter.health / fighter.maxHealth).clamp(0.0, 1.0).toDouble();
    final energy = (fighter.energy / fighter.maxEnergy).clamp(0.0, 1.0).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: MFText.small.copyWith(fontSize: 14, color: MFDark.text)),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: health,
          color: color,
          backgroundColor: MFDark.tile,
          minHeight: 8,
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: energy,
          color: const Color(0xFFFFC857),
          backgroundColor: MFDark.tile,
          minHeight: 5,
        ),
      ],
    );
  }
}

class _AbilityBar extends StatelessWidget {
  const _AbilityBar({
    required this.snapshot,
    required this.playerId,
    required this.notice,
    required this.onUse,
  });

  final BattleSnapshot snapshot;
  final String playerId;
  final String? notice;
  final void Function(String abilityId) onUse;

  @override
  Widget build(BuildContext context) {
    final me = snapshot.fighter(playerId);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (notice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(notice!, style: MFText.small.copyWith(color: MFDark.text)),
          ),
        Row(
          children: [
            for (final ability in abilityCatalog.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _AbilityButton(
                    ability: ability,
                    cooldown: me.cooldownOf(ability.id),
                    affordable: me.energy >= ability.energyCost && me.health > 0,
                    onPressed: () => onUse(ability.id),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _AbilityButton extends StatelessWidget {
  const _AbilityButton({
    required this.ability,
    required this.cooldown,
    required this.affordable,
    required this.onPressed,
  });

  final Ability ability;
  final double cooldown;
  final bool affordable;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ready = cooldown <= 0 && affordable;
    final color = switch (ability.id) {
      'ember_lash' => const Color(0xFFB8432F),
      'thunder_fang' => const Color(0xFF2C6FAE),
      _ => const Color(0xFF5B47C4),
    };
    return FilledButton(
      onPressed: ready ? onPressed : null,
      style: FilledButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: color.withValues(alpha: 0.35),
        disabledForegroundColor: Colors.white70,
        minimumSize: const Size(0, 76),
        padding: const EdgeInsets.all(6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: ready ? const Color(0xFFFFC857) : Colors.white24, width: 2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(ability.name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
          Text(
            cooldown > 0
                ? '${cooldown.toStringAsFixed(1)} sn'
                : '${ability.energyCost.toInt()} enerji',
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({
    required this.won,
    required this.draw,
    required this.rewards,
    required this.rakip,
    required this.onShare,
  });

  final bool won;
  final bool draw;
  final MatchRewards rewards;
  final RakipTuru rakip;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final title = draw ? 'Berabere' : (won ? 'Zafer' : 'Yenilgi');
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: MFCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: MFText.title),
            const SizedBox(height: 12),
            Text('+${rewards.coins} altın   +${rewards.xp} XP', style: MFText.body),
            const SizedBox(height: 8),
            Text(
              won
                  ? rakip.altin > 1
                      ? '${rakip.ad} yenildi, altının ${'${rakip.altin}'.replaceAll('.', ',')} katını aldın.'
                      : '${rakip.ad} yenildi.'
                  : draw
                      ? '${rakip.ad} ile başa baş.'
                      : '${rakip.ad} kazandı. Spor yaptıkça ejderhan güçlenir.',
              textAlign: TextAlign.center,
              style: MFText.muted,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Lobiye dön'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context)
                  .pushReplacement(MaterialPageRoute<void>(builder: (_) => const DukkanScreen())),
              icon: const Icon(Icons.storefront_rounded),
              label: const Text('Dükkana git'),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: onShare,
              icon: const Icon(Icons.share_rounded),
              label: const Text('Medyada paylaş'),
            ),
          ],
        ),
      ),
    );
  }
}
