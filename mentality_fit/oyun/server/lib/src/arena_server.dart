import 'dart:async';
import 'dart:io';

import 'package:arena_core/arena_core.dart';

import 'auth.dart';
import 'ledger.dart';

const int _maxMessagesPerSecond = 20;
const Duration _reconnectGrace = Duration(seconds: 15);
const int _maxLevelGap = 3;

class _RateWindow {
  int _count = 0;
  int _windowStartMs = 0;

  bool allow(int nowMs) {
    if (nowMs - _windowStartMs >= 1000) {
      _windowStartMs = nowMs;
      _count = 0;
    }
    _count++;
    return _count <= _maxMessagesPerSecond;
  }
}

class _Session {
  _Session(this.playerId, this.socket);

  final String playerId;
  final WebSocket socket;
  final _RateWindow rate = _RateWindow();
  PetStats? pet;
  String? battleId;
}

/// Matchmaking, battle ticking and reward settlement over WebSockets.
class ArenaServer {
  ArenaServer({
    required this.verifier,
    required this.ledger,
    this.tickInterval = const Duration(milliseconds: 100),
  });

  final TokenVerifier verifier;
  final RewardLedger ledger;
  final Duration tickInterval;

  final Map<String, _Session> _sessions = {};
  final Map<String, Timer> _graceTimers = {};
  final List<String> _queue = [];
  final Map<String, Battle> _battles = {};
  final Map<String, String> _playerBattle = {};
  Timer? _ticker;
  int _battleSeq = 0;

  Future<HttpServer> start({required int port, InternetAddress? address}) async {
    final server = await HttpServer.bind(address ?? InternetAddress.anyIPv4, port);
    server.listen((request) => unawaited(_handleHttp(request)));
    return server;
  }

  Future<void> _handleHttp(HttpRequest request) async {
    if (request.uri.path == '/health') {
      request.response.write('ok');
      await request.response.close();
      return;
    }
    if (request.uri.path != '/ws' || !WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    final token = _bearerToken(request);
    final playerId = token == null ? null : await verifier.verify(token);
    if (playerId == null) {
      request.response.statusCode = HttpStatus.unauthorized;
      await request.response.close();
      return;
    }
    final socket = await WebSocketTransformer.upgrade(request);
    _onConnect(playerId, socket);
  }

  String? _bearerToken(HttpRequest request) {
    final header = request.headers.value(HttpHeaders.authorizationHeader);
    if (header == null || !header.startsWith('Bearer ')) return null;
    return header.substring(7);
  }

  void _onConnect(String playerId, WebSocket socket) {
    _graceTimers.remove(playerId)?.cancel();
    unawaited(_sessions[playerId]?.socket.close(WebSocketStatus.normalClosure, 'replaced'));

    final session = _Session(playerId, socket)..battleId = _playerBattle[playerId];
    _sessions[playerId] = session;
    socket.listen(
      (data) => _onMessage(session, data),
      onDone: () => _onDisconnect(session),
      onError: (Object _) => _onDisconnect(session),
    );

    _send(session, 'connected', {'playerId': playerId});
    final battle = session.battleId == null ? null : _battles[session.battleId];
    if (battle != null) {
      _send(session, 'state', {'state': battle.toJson(), 'events': <Map<String, dynamic>>[]});
    }
  }

  void _onDisconnect(_Session session) {
    if (!identical(_sessions[session.playerId], session)) return;
    _sessions.remove(session.playerId);
    _queue.remove(session.playerId);

    final battleId = _playerBattle[session.playerId];
    if (battleId == null) return;
    _graceTimers[session.playerId] = Timer(_reconnectGrace, () {
      _graceTimers.remove(session.playerId);
      if (_sessions.containsKey(session.playerId)) return;
      final battle = _battles[battleId];
      if (battle != null && !battle.isOver) {
        battle.forfeit(session.playerId);
        unawaited(_finishBattle(battle));
      }
    });
  }

  void _onMessage(_Session session, dynamic data) {
    if (!session.rate.allow(DateTime.now().millisecondsSinceEpoch)) {
      _sendError(session, 'Too many messages');
      return;
    }
    if (data is! String) {
      _sendError(session, 'Binary frames are not supported');
      return;
    }

    final ClientMessage message;
    try {
      message = parseClientMessage(data);
    } on ProtocolException catch (e) {
      _sendError(session, e.message);
      return;
    } on FormatException {
      _sendError(session, 'Malformed JSON');
      return;
    }

    switch (message) {
      case JoinQueueMessage(:final pet):
        _joinQueue(session, pet);
        break;
      case AbilityMessage(:final abilityId):
        _useAbility(session, abilityId);
        break;
      case LeaveQueueMessage():
        _queue.remove(session.playerId);
        _send(session, 'left_queue');
        break;
    }
  }

  void _joinQueue(_Session session, PetStats pet) {
    if (session.battleId != null) {
      _sendError(session, 'Already in a battle');
      return;
    }
    if (_queue.contains(session.playerId)) {
      _sendError(session, 'Already queued');
      return;
    }
    session.pet = pet;
    _queue.add(session.playerId);
    _send(session, 'queued', {'position': _queue.length});
    _tryMatch();
  }

  /// Pairs queued players whose levels are close. FIFO within that window.
  void _tryMatch() {
    var matched = true;
    while (matched) {
      matched = false;
      search:
      for (var i = 0; i < _queue.length; i++) {
        final a = _sessions[_queue[i]];
        if (a == null || a.pet == null) continue;
        for (var j = i + 1; j < _queue.length; j++) {
          final b = _sessions[_queue[j]];
          if (b == null || b.pet == null) continue;
          if ((a.pet!.level - b.pet!.level).abs() > _maxLevelGap) continue;
          _queue.removeAt(j);
          _queue.removeAt(i);
          _startBattle(a, b);
          matched = true;
          break search;
        }
      }
    }
  }

  void _startBattle(_Session a, _Session b) {
    final id = 'battle-${++_battleSeq}-${DateTime.now().microsecondsSinceEpoch}';
    final battle = Battle(
      id: id,
      firstId: a.playerId,
      firstPet: a.pet!,
      secondId: b.playerId,
      secondPet: b.pet!,
    );
    _battles[id] = battle;
    _playerBattle[a.playerId] = id;
    _playerBattle[b.playerId] = id;
    a.battleId = id;
    b.battleId = id;
    _send(a, 'matched', {'battleId': id, 'opponentId': b.playerId});
    _send(b, 'matched', {'battleId': id, 'opponentId': a.playerId});
    _ticker ??= Timer.periodic(tickInterval, (_) => _tick());
  }

  void _useAbility(_Session session, String abilityId) {
    final battleId = session.battleId;
    final battle = battleId == null ? null : _battles[battleId];
    if (battle == null) {
      _sendError(session, 'Not in an active battle');
      return;
    }
    final result = battle.cast(session.playerId, abilityId);
    if (!result.ok) {
      _send(session, 'ability_rejected', {
        'abilityId': abilityId,
        'reason': result.error!.name,
      });
    }
  }

  void _tick() {
    final seconds = tickInterval.inMicroseconds / Duration.microsecondsPerSecond;
    for (final battle in _battles.values.toList()) {
      battle.tick(seconds);
      _broadcast(battle, 'state', {
        'state': battle.toJson(),
        'events': battle.drainEvents(),
      });
      if (battle.isOver) unawaited(_finishBattle(battle));
    }
    if (_battles.isEmpty) {
      _ticker?.cancel();
      _ticker = null;
    }
  }

  Future<void> _finishBattle(Battle battle) async {
    if (_battles.remove(battle.id) == null) return;
    for (final fighter in [battle.first, battle.second]) {
      final playerId = fighter.playerId;
      _playerBattle.remove(playerId);
      final session = _sessions[playerId];
      session?.battleId = null;

      final rewards = RewardCalculator.forOutcome(
        won: battle.winnerId == playerId,
        draw: battle.winnerId == null,
        level: fighter.pet.level,
      );
      await ledger.grant(playerId, battle.id, rewards);
      if (session != null) {
        _send(session, 'ended', {
          'battleId': battle.id,
          'winnerId': battle.winnerId,
          'rewards': rewards.toJson(),
        });
      }
    }
  }

  void _broadcast(Battle battle, String type, Map<String, dynamic> body) {
    for (final playerId in battle.playerIds) {
      final session = _sessions[playerId];
      if (session != null) _send(session, type, body);
    }
  }

  void _send(_Session session, String type, [Map<String, dynamic> body = const {}]) {
    if (session.socket.readyState != WebSocket.open) return;
    session.socket.add(encodeServerMessage(type, body));
  }

  void _sendError(_Session session, String message) =>
      _send(session, 'error', {'message': message});
}
