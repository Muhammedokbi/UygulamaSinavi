import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arena_core/arena_core.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'esya.dart';
import 'pet_view.dart';

class _Popup {
  _Popup(this.targetId, this.text);

  final String targetId;
  final String text;
  double life = 0.9;
}

class _Bolt {
  _Bolt(this.attackerId, this.targetId, this.color, this.life);

  final String attackerId;
  final String targetId;
  final Color color;
  double life;
}

/// Flame world for the battle arena. Renders the server's authoritative
/// snapshot and purely cosmetic effects. It never decides outcomes.
class BattleGame extends FlameGame {
  BattleGame({required this.localPlayerId, this.look = const PetLook()});

  final String localPlayerId;

  /// Oyuncunun ejderhasının üstündekiler; rakip her zaman tam donanımlıdır.
  final PetLook look;
  BattleSnapshot? _snapshot;
  double _time = 0;
  final Map<String, double> _flash = {};
  final List<_Bolt> _bolts = [];
  final List<_Popup> _popups = [];
  final Map<String, ui.Image> _art = {};

  /// Sprite layers, drawn bottom to top. All share one 512x512 canvas and
  /// face right, so equipment stays aligned with the body.
  static const List<String> _layers = ['base', 'armor', 'helmet'];
  static const double _spriteSize = 190;

  @override
  Future<void> onLoad() async {
    images.prefix = 'assets/oyun/';
    for (final name in [
      'arena',
      ...{for (final layer in _layers) 'fire_$layer', for (final (ad, _) in look.katmanlar) ad},
    ]) {
      _art[name] = await images.load('$name.png');
    }
  }

  void applySnapshot(BattleSnapshot snapshot) => _snapshot = snapshot;

  void onHit(String attackerId, String targetId, {required double damage, required bool blocked}) {
    _popups.add(_Popup(targetId, damage > 0 ? '-${damage.round()}' : 'Engellendi'));
    _flash[targetId] = 0.3;
    _bolts.add(
      _Bolt(
        attackerId,
        targetId,
        blocked ? const Color(0xFF7FDBFF) : const Color(0xFFFF8A3D),
        0.45,
      ),
    );
  }

  void onShield(String playerId) => _flash[playerId] = 0.25;

  @override
  void update(double dt) {
    super.update(dt);
    _time += dt;
    for (final key in _flash.keys.toList()) {
      _flash[key] = math.max(0.0, _flash[key]! - dt);
    }
    for (final bolt in _bolts) {
      bolt.life -= dt;
    }
    _bolts.removeWhere((bolt) => bolt.life <= 0);
    for (final popup in _popups) {
      popup.life -= dt;
    }
    _popups.removeWhere((popup) => popup.life <= 0);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    _drawBackground(canvas, w, h);

    final snapshot = _snapshot;
    if (snapshot == null) return;
    for (final fighter in snapshot.fighters) {
      _drawFighter(canvas, fighter, fighter.playerId == localPlayerId);
    }
    for (final bolt in _bolts) {
      _drawBolt(canvas, bolt);
    }
    for (final popup in _popups) {
      final rise = (0.9 - popup.life) * 50;
      _drawLabel(
        canvas,
        popup.text,
        _anchor(popup.targetId).translate(0, -70 - rise),
        fontSize: 26,
        color: const Color(0xFFFFE27A),
      );
    }
  }

  Offset _anchor(String playerId) {
    final isLocal = playerId == localPlayerId;
    return Offset(size.x * (isLocal ? 0.27 : 0.73), size.y * (isLocal ? 0.68 : 0.56));
  }

  void _drawBackground(Canvas canvas, double w, double h) {
    final image = _art['arena'];
    if (image == null) return;
    paintImage(
      canvas: canvas,
      rect: Rect.fromLTWH(0, 0, w, h),
      image: image,
      fit: BoxFit.cover,
      alignment: Alignment.bottomCenter,
    );
  }

  void _drawFighter(Canvas canvas, FighterSnapshot fighter, bool isLocal) {
    final center = _anchor(fighter.playerId);
    final bob = math.sin(_time * 3 + (isLocal ? 0 : 1.6)) * 5;
    final c = center.translate(0, bob);
    final side = math.min(_spriteSize, size.x * 0.48) * evreOf(fighter.pet.level).boy;
    final flash = _flash[fighter.playerId] ?? 0;

    canvas.drawOval(
      Rect.fromCenter(
        center: center.translate(0, side * 0.4),
        width: side * 0.7,
        height: side * 0.14,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.4),
    );

    canvas.save();
    canvas.translate(c.dx, c.dy);
    if (!isLocal) canvas.scale(-1, 1);
    final target = Rect.fromCenter(center: Offset.zero, width: side, height: side);
    final paint = Paint()..filterQuality = FilterQuality.medium;
    if (flash > 0) {
      paint.colorFilter = ColorFilter.mode(
        Colors.white.withValues(alpha: math.min(1.0, flash * 2)),
        BlendMode.srcATop,
      );
    }
    final flashFilter = paint.colorFilter;
    final layers = isLocal
        ? look.katmanlar
        : [for (final l in _layers) ('fire_$l', null as ColorFilter?)];
    for (final (layer, tint) in layers) {
      final image = _art[layer];
      if (image == null) continue;
      paint.colorFilter = flashFilter ?? tint;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        target,
        paint,
      );
    }
    canvas.restore();

    if (fighter.shield > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: c, width: side, height: side * 0.9),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFF7FDBFF).withValues(alpha: 0.75),
      );
    }

    _drawHealthBar(canvas, center.translate(0, -side * 0.52), fighter);
    _drawLabel(canvas, 'Sv. ${fighter.pet.level}', center.translate(0, side * 0.46));
  }

  void _drawHealthBar(Canvas canvas, Offset at, FighterSnapshot fighter) {
    const width = 120.0;
    final ratio = (fighter.health / fighter.maxHealth).clamp(0.0, 1.0).toDouble();
    final bg = RRect.fromRectAndRadius(
      Rect.fromCenter(center: at, width: width, height: 10),
      const Radius.circular(5),
    );
    canvas.drawRRect(bg, Paint()..color = Colors.black54);
    final fill = RRect.fromRectAndRadius(
      Rect.fromLTWH(at.dx - width / 2, at.dy - 5, width * ratio, 10),
      const Radius.circular(5),
    );
    canvas.drawRRect(fill, Paint()..color = const Color(0xFF6CFF8C));
  }

  void _drawBolt(Canvas canvas, _Bolt bolt) {
    final from = _anchor(bolt.attackerId);
    final to = _anchor(bolt.targetId);
    final alpha = math.min(1.0, math.max(0.0, bolt.life / 0.45));
    final path = Path()..moveTo(from.dx, from.dy);
    for (var i = 1; i <= 6; i++) {
      final t = i / 6;
      final jitter = (i.isEven ? 1 : -1) * 14 * math.sin(_time * 40 + i);
      path.lineTo(from.dx + (to.dx - from.dx) * t, from.dy + (to.dy - from.dy) * t + jitter);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = bolt.color.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset at, {
    double fontSize = 13,
    Color color = Colors.white,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          shadows: const [Shadow(offset: Offset(0, 2), blurRadius: 2)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at - Offset(painter.width / 2, 0));
  }
}
