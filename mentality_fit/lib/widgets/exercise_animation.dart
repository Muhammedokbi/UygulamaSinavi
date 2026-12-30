import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/store.dart' show Exercise, exerciseById;
import '../theme.dart';
import 'more_motions.dart';

/// Yandan görünüm iskelet pozu. Koordinatlar 0..1 kutusunda (y aşağı doğru).
class Pose {
  final Offset head, shoulder, elbow, hand, hip, knee, foot;
  // Arkadaki (uzak) kol/bacak. Verilmezse öndekinin hafif kaydırılmış kopyası çizilir.
  final Offset? elbow2, hand2, knee2, foot2;
  const Pose({
    required this.head,
    required this.shoulder,
    required this.elbow,
    required this.hand,
    required this.hip,
    required this.knee,
    required this.foot,
    this.elbow2,
    this.hand2,
    this.knee2,
    this.foot2,
  });

  static const _off = Offset(-.025, 0);
  Offset get backElbow => elbow2 ?? elbow + _off;
  Offset get backHand => hand2 ?? hand + _off;
  Offset get backKnee => knee2 ?? knee + _off;
  Offset get backFoot => foot2 ?? foot + _off;

  static Pose lerp(Pose a, Pose b, double t) => Pose(
        head: Offset.lerp(a.head, b.head, t)!,
        shoulder: Offset.lerp(a.shoulder, b.shoulder, t)!,
        elbow: Offset.lerp(a.elbow, b.elbow, t)!,
        hand: Offset.lerp(a.hand, b.hand, t)!,
        hip: Offset.lerp(a.hip, b.hip, t)!,
        knee: Offset.lerp(a.knee, b.knee, t)!,
        foot: Offset.lerp(a.foot, b.foot, t)!,
        elbow2: Offset.lerp(a.backElbow, b.backElbow, t),
        hand2: Offset.lerp(a.backHand, b.backHand, t),
        knee2: Offset.lerp(a.backKnee, b.backKnee, t),
        foot2: Offset.lerp(a.backFoot, b.backFoot, t),
      );
}

enum Gear { barbell, dumbbell, none }

enum Prop { floor, bench, pullBar, seat, lowBench, midBar, dipBar, pad, wall, bike, water }

class Motion {
  final Pose start;
  final Pose end;
  final Gear gear;
  final Prop prop;
  const Motion(this.start, this.end, {this.gear = Gear.barbell, this.prop = Prop.floor});
}

const _standing = Pose(
  head: Offset(.50, .13),
  shoulder: Offset(.50, .25),
  elbow: Offset(.53, .40),
  hand: Offset(.54, .54),
  hip: Offset(.50, .55),
  knee: Offset(.51, .74),
  foot: Offset(.50, .92),
);

/// Her hareketin başlangıç ve bitiş pozu.
const motions = <String, Motion>{
  'squat': Motion(
    Pose(
        head: Offset(.50, .13),
        shoulder: Offset(.50, .25),
        elbow: Offset(.42, .32),
        hand: Offset(.47, .23),
        hip: Offset(.50, .55),
        knee: Offset(.52, .74),
        foot: Offset(.50, .92)),
    Pose(
        head: Offset(.62, .36),
        shoulder: Offset(.57, .46),
        elbow: Offset(.48, .53),
        hand: Offset(.54, .44),
        hip: Offset(.36, .68),
        knee: Offset(.64, .72),
        foot: Offset(.50, .92)),
  ),
  'bench': Motion(
    Pose(
        head: Offset(.17, .58),
        shoulder: Offset(.28, .62),
        elbow: Offset(.30, .44),
        hand: Offset(.30, .26),
        hip: Offset(.62, .62),
        knee: Offset(.78, .52),
        foot: Offset(.84, .90)),
    Pose(
        head: Offset(.17, .58),
        shoulder: Offset(.28, .62),
        elbow: Offset(.20, .66),
        hand: Offset(.31, .50),
        hip: Offset(.62, .62),
        knee: Offset(.78, .52),
        foot: Offset(.84, .90)),
    prop: Prop.bench,
  ),
  'deadlift': Motion(
    Pose(
        head: Offset(.68, .36),
        shoulder: Offset(.60, .42),
        elbow: Offset(.60, .60),
        hand: Offset(.58, .79),
        hip: Offset(.38, .56),
        knee: Offset(.56, .72),
        foot: Offset(.50, .92)),
    Pose(
        head: Offset(.50, .13),
        shoulder: Offset(.49, .25),
        elbow: Offset(.51, .40),
        hand: Offset(.53, .55),
        hip: Offset(.49, .55),
        knee: Offset(.51, .74),
        foot: Offset(.50, .92)),
  ),
  'ohp': Motion(
    Pose(
        head: Offset(.50, .13),
        shoulder: Offset(.50, .25),
        elbow: Offset(.60, .32),
        hand: Offset(.56, .22),
        hip: Offset(.50, .55),
        knee: Offset(.51, .74),
        foot: Offset(.50, .92)),
    Pose(
        head: Offset(.49, .13),
        shoulder: Offset(.50, .25),
        elbow: Offset(.54, .13),
        hand: Offset(.52, .02),
        hip: Offset(.50, .55),
        knee: Offset(.51, .74),
        foot: Offset(.50, .92)),
  ),
  'row': Motion(
    Pose(
        head: Offset(.73, .31),
        shoulder: Offset(.65, .37),
        elbow: Offset(.66, .53),
        hand: Offset(.65, .69),
        hip: Offset(.40, .52),
        knee: Offset(.53, .72),
        foot: Offset(.48, .92)),
    Pose(
        head: Offset(.73, .31),
        shoulder: Offset(.65, .37),
        elbow: Offset(.47, .40),
        hand: Offset(.56, .53),
        hip: Offset(.40, .52),
        knee: Offset(.53, .72),
        foot: Offset(.48, .92)),
  ),
  'curl': Motion(
    _standing,
    Pose(
        head: Offset(.50, .13),
        shoulder: Offset(.50, .25),
        elbow: Offset(.52, .40),
        hand: Offset(.62, .27),
        hip: Offset(.50, .55),
        knee: Offset(.51, .74),
        foot: Offset(.50, .92)),
    gear: Gear.dumbbell,
  ),
  'pullup': Motion(
    Pose(
        head: Offset(.54, .22),
        shoulder: Offset(.50, .30),
        elbow: Offset(.51, .18),
        hand: Offset(.50, .07),
        hip: Offset(.50, .60),
        knee: Offset(.47, .77),
        foot: Offset(.50, .93)),
    Pose(
        head: Offset(.55, .03),
        shoulder: Offset(.50, .15),
        elbow: Offset(.62, .17),
        hand: Offset(.50, .07),
        hip: Offset(.50, .45),
        knee: Offset(.47, .62),
        foot: Offset(.50, .78)),
    gear: Gear.none,
    prop: Prop.pullBar,
  ),
  'pushup': Motion(
    Pose(
        head: Offset(.80, .47),
        shoulder: Offset(.71, .53),
        elbow: Offset(.71, .67),
        hand: Offset(.71, .82),
        hip: Offset(.42, .65),
        knee: Offset(.28, .73),
        foot: Offset(.13, .82)),
    Pose(
        head: Offset(.80, .68),
        shoulder: Offset(.71, .72),
        elbow: Offset(.62, .72),
        hand: Offset(.71, .82),
        hip: Offset(.42, .76),
        knee: Offset(.28, .79),
        foot: Offset(.13, .82)),
    gear: Gear.none,
  ),
  'airsquat': Motion(
    Pose(
        head: Offset(.50, .13),
        shoulder: Offset(.50, .25),
        elbow: Offset(.53, .40),
        hand: Offset(.54, .54),
        hip: Offset(.50, .55),
        knee: Offset(.52, .74),
        foot: Offset(.50, .92)),
    Pose(
        head: Offset(.60, .36),
        shoulder: Offset(.56, .46),
        elbow: Offset(.68, .46),
        hand: Offset(.80, .45),
        hip: Offset(.36, .68),
        knee: Offset(.64, .72),
        foot: Offset(.50, .92)),
    gear: Gear.none,
  ),
  'lunge': Motion(
    Pose(
        head: Offset(.50, .13),
        shoulder: Offset(.50, .25),
        elbow: Offset(.51, .40),
        hand: Offset(.50, .53),
        hip: Offset(.50, .55),
        knee: Offset(.52, .74),
        foot: Offset(.52, .92),
        knee2: Offset(.48, .74),
        foot2: Offset(.47, .92)),
    Pose(
        head: Offset(.47, .31),
        shoulder: Offset(.47, .43),
        elbow: Offset(.48, .57),
        hand: Offset(.47, .69),
        hip: Offset(.47, .71),
        knee: Offset(.65, .72),
        foot: Offset(.65, .92),
        knee2: Offset(.36, .90),
        foot2: Offset(.20, .92)),
    gear: Gear.none,
  ),
  'bridge': Motion(
    Pose(
        head: Offset(.14, .87),
        shoulder: Offset(.25, .88),
        elbow: Offset(.36, .91),
        hand: Offset(.46, .91),
        hip: Offset(.50, .88),
        knee: Offset(.66, .68),
        foot: Offset(.75, .92)),
    Pose(
        head: Offset(.14, .87),
        shoulder: Offset(.25, .86),
        elbow: Offset(.36, .91),
        hand: Offset(.46, .91),
        hip: Offset(.50, .66),
        knee: Offset(.69, .62),
        foot: Offset(.75, .92)),
    gear: Gear.none,
  ),
  'plank': Motion(
    Pose(
        head: Offset(.80, .62),
        shoulder: Offset(.70, .66),
        elbow: Offset(.70, .86),
        hand: Offset(.82, .87),
        hip: Offset(.42, .70),
        knee: Offset(.28, .76),
        foot: Offset(.13, .84)),
    Pose(
        head: Offset(.80, .61),
        shoulder: Offset(.70, .65),
        elbow: Offset(.70, .86),
        hand: Offset(.82, .87),
        hip: Offset(.42, .68),
        knee: Offset(.28, .75),
        foot: Offset(.13, .84)),
    gear: Gear.none,
  ),
  'crunch': Motion(
    Pose(
        head: Offset(.17, .85),
        shoulder: Offset(.28, .87),
        elbow: Offset(.22, .77),
        hand: Offset(.16, .81),
        hip: Offset(.52, .88),
        knee: Offset(.64, .67),
        foot: Offset(.77, .92)),
    Pose(
        head: Offset(.33, .66),
        shoulder: Offset(.37, .75),
        elbow: Offset(.34, .62),
        hand: Offset(.30, .62),
        hip: Offset(.52, .88),
        knee: Offset(.64, .67),
        foot: Offset(.77, .92)),
    gear: Gear.none,
  ),
  'jack': Motion(
    Pose(
        head: Offset(.50, .13),
        shoulder: Offset(.50, .25),
        elbow: Offset(.54, .40),
        hand: Offset(.55, .54),
        hip: Offset(.50, .55),
        knee: Offset(.51, .74),
        foot: Offset(.51, .92),
        elbow2: Offset(.46, .40),
        hand2: Offset(.45, .54),
        knee2: Offset(.49, .74),
        foot2: Offset(.49, .92)),
    Pose(
        head: Offset(.50, .11),
        shoulder: Offset(.50, .23),
        elbow: Offset(.63, .14),
        hand: Offset(.68, .03),
        hip: Offset(.50, .53),
        knee: Offset(.59, .72),
        foot: Offset(.66, .90),
        elbow2: Offset(.37, .14),
        hand2: Offset(.32, .03),
        knee2: Offset(.41, .72),
        foot2: Offset(.34, .90)),
    gear: Gear.none,
  ),
  'climber': Motion(
    Pose(
        head: Offset(.80, .47),
        shoulder: Offset(.71, .53),
        elbow: Offset(.71, .67),
        hand: Offset(.71, .82),
        hip: Offset(.42, .62),
        knee: Offset(.28, .72),
        foot: Offset(.13, .82),
        knee2: Offset(.56, .72),
        foot2: Offset(.44, .80)),
    Pose(
        head: Offset(.80, .47),
        shoulder: Offset(.71, .53),
        elbow: Offset(.71, .67),
        hand: Offset(.71, .82),
        hip: Offset(.42, .62),
        knee: Offset(.58, .72),
        foot: Offset(.46, .80),
        knee2: Offset(.28, .72),
        foot2: Offset(.13, .82)),
    gear: Gear.none,
  ),
};

/// Hareketi döngüde gösteren animasyon (videonun yerine geçen canlı gösterim).
class ExerciseAnimation extends StatefulWidget {
  final String exerciseId;
  final bool playing;
  final Color? figure; // boşsa temanın metin rengi
  final Color accent;
  final double strokeScale;
  const ExerciseAnimation({
    super.key,
    required this.exerciseId,
    this.playing = true,
    this.figure,
    this.accent = MFColors.bright,
    this.strokeScale = 1,
  });

  @override
  State<ExerciseAnimation> createState() => _ExerciseAnimationState();
}

class _ExerciseAnimationState extends State<ExerciseAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant ExerciseAnimation old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final reduce = WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.disableAnimations;
    if (widget.playing && !reduce) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      _c.value = 0.35;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = exerciseById(widget.exerciseId);
    final base = motions[e.id] ?? motions[e.pattern] ?? moreMotions[e.pattern] ?? motions['airsquat']!;
    final motion = Motion(base.start, base.end,
        gear: switch (e.gear) { 'b' => Gear.barbell, 'd' => Gear.dumbbell, '' => Gear.none, _ => base.gear },
        prop: base.prop);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        // Aşağı-yukarı tempo: in, kısa bekleme, out, kısa bekleme.
        final v = _c.value;
        double ease(double x) => (1 - math.cos(x.clamp(0.0, 1.0) * math.pi)) / 2;
        final t = v < .5 ? ease(v / .4) : 1 - ease((v - .5) / .4);
        return CustomPaint(
          size: Size.infinite,
          painter: _FigurePainter(
            pose: Pose.lerp(motion.start, motion.end, t),
            motion: motion,
            figure: widget.figure ?? MFColors.text,
            accent: widget.accent,
            strokeScale: widget.strokeScale,
          ),
        );
      },
    );
  }
}

class _FigurePainter extends CustomPainter {
  final Pose pose;
  final Motion motion;
  final Color figure;
  final Color accent;
  final double strokeScale;
  _FigurePainter(
      {required this.pose,
      required this.motion,
      required this.figure,
      required this.accent,
      required this.strokeScale});

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final dx = (size.width - s) / 2, dy = (size.height - s) / 2;
    Offset p(Offset o) => Offset(dx + o.dx * s, dy + o.dy * s);

    final w = s * 0.055 * strokeScale;
    final limb = Paint()
      ..color = figure
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final back = Paint()
      ..color = figure.withValues(alpha: 0.28)
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final accentFill = Paint()..color = accent;
    final propPaint = Paint()
      ..color = figure.withValues(alpha: 0.18)
      ..strokeWidth = w * 0.7
      ..strokeCap = StrokeCap.round;

    // Zemin / sehpa / bar
    canvas.drawLine(p(const Offset(.06, .955)), p(const Offset(.94, .955)), propPaint);
    if (motion.prop == Prop.bench) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromPoints(p(const Offset(.10, .67)), p(const Offset(.70, .73))),
              Radius.circular(w)),
          Paint()..color = figure.withValues(alpha: 0.18));
      canvas.drawLine(p(const Offset(.22, .73)), p(const Offset(.22, .95)), propPaint);
      canvas.drawLine(p(const Offset(.60, .73)), p(const Offset(.60, .95)), propPaint);
    }
    if (motion.prop == Prop.pullBar) {
      canvas.drawLine(p(const Offset(.12, .07)), p(const Offset(.88, .07)), propPaint);
    }
    void line(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(p(Offset(x1, y1)), p(Offset(x2, y2)), propPaint);
    switch (motion.prop) {
      case Prop.seat:
        line(.32, .74, .54, .74);
        line(.43, .74, .43, .95);
      case Prop.lowBench:
        line(.14, .68, .34, .68);
        line(.24, .68, .24, .95);
      case Prop.midBar:
        line(.14, .38, .50, .38);
      case Prop.dipBar:
        line(.36, .57, .68, .57);
        line(.64, .57, .64, .95);
      case Prop.pad:
        line(.40, .63, .54, .63);
        line(.47, .63, .47, .95);
      case Prop.wall:
        line(.86, .12, .86, .95);
      case Prop.bike:
        line(.34, .53, .46, .53);
        line(.40, .53, .54, .82);
        line(.71, .43, .74, .82);
        line(.54, .82, .74, .82);
      case Prop.water:
        line(.06, .62, .94, .62);
      case Prop.floor || Prop.bench || Prop.pullBar:
        break;
    }

    // Arkadaki (uzak) kol ve bacak
    canvas.drawLine(p(pose.hip), p(pose.backKnee), back);
    canvas.drawLine(p(pose.backKnee), p(pose.backFoot), back);
    canvas.drawLine(p(pose.shoulder), p(pose.backElbow), back);
    canvas.drawLine(p(pose.backElbow), p(pose.backHand), back);

    // Gövde, bacak, kol
    canvas.drawLine(p(pose.shoulder), p(pose.hip), limb..strokeWidth = w * 1.45);
    limb.strokeWidth = w;
    canvas.drawLine(p(pose.hip), p(pose.knee), limb);
    canvas.drawLine(p(pose.knee), p(pose.foot), limb);
    canvas.drawLine(p(pose.shoulder), p(pose.elbow), limb);
    canvas.drawLine(p(pose.elbow), p(pose.hand), limb);
    // Ayak
    canvas.drawLine(p(pose.foot), p(pose.foot + const Offset(.06, 0)), limb);
    // Ekipman: yandan bakınca halter plakası daire olarak görünür
    switch (motion.gear) {
      case Gear.barbell:
        canvas.drawCircle(p(pose.hand), s * 0.08, accentFill);
        canvas.drawCircle(p(pose.hand), s * 0.022, Paint()..color = figure);
      case Gear.dumbbell:
        canvas.drawCircle(p(pose.hand), s * 0.045, accentFill);
      case Gear.none:
        break;
    }
    // Baş en üstte çizilir ki plaka yüzü kapatmasın
    canvas.drawCircle(p(pose.head), s * 0.055, Paint()..color = figure);
  }

  @override
  bool shouldRepaint(covariant _FigurePainter old) => true;
}

/// Hareketin (ya da kalıbının) çizilmiş bir figürü var mı?
bool hasMotion(Exercise e) =>
    motions.containsKey(e.id) || motions.containsKey(e.pattern) || moreMotions.containsKey(e.pattern);
