import 'package:flutter_test/flutter_test.dart';
import 'package:mentality_fit/data/pose_engine.dart';
import 'package:mentality_fit/data/rep_counter.dart';

/// Önden görünen basit bir insan: dizleri [kneeBend] kadar bükülmüş.
Map<J, Lm> body({double kneeAngle = 180, double kneeSpread = 1}) {
  // Kalça (y=100), diz (y=150), ayak bileği. Diz açısını ayak bileğini kaydırarak üret.
  final rad = (180 - kneeAngle) * 3.14159265 / 180;
  Lm ankle(double kx) => Lm(kx - 50 * _sin(rad), 150 + 50 * _cos(rad));
  final lk = 80.0 - 10 * (1 - kneeSpread), rk = 120.0 + 10 * (1 - kneeSpread);
  return {
    J.nose: const Lm(100, 20),
    J.lShoulder: const Lm(80, 40),
    J.rShoulder: const Lm(120, 40),
    J.lHip: const Lm(85, 100),
    J.rHip: const Lm(115, 100),
    J.lKnee: Lm(lk, 150),
    J.rKnee: Lm(rk, 150),
    J.lAnkle: ankle(85),
    J.rAnkle: ankle(115),
    J.lElbow: const Lm(75, 70),
    J.rElbow: const Lm(125, 70),
    J.lWrist: const Lm(75, 100),
    J.rWrist: const Lm(125, 100),
  };
}

double _sin(double x) => x - x * x * x / 6 + x * x * x * x * x / 120;
double _cos(double x) => 1 - x * x / 2 + x * x * x * x / 24;

void main() {
  test('angleAt measures a right angle', () {
    expect(angleAt(const Lm(0, 1), const Lm(0, 0), const Lm(1, 0)), closeTo(90, .01));
  });

  test('full squat counts as a good rep, half squat as partial', () {
    final c = RepCounter(trackSpecs['airsquat']!);
    for (final a in <double>[178, 150, 120, 95, 120, 150, 178]) {
      c.update(body(kneeAngle: a));
    }
    expect(c.good, 1);
    expect(c.partial, 0);

    for (final a in <double>[178, 150, 130, 150, 178]) {
      c.update(body(kneeAngle: a));
    }
    expect(c.good, 1);
    expect(c.partial, 1);
  });

  test('hidden legs ask the user to step back', () {
    final c = RepCounter(trackSpecs['airsquat']!);
    final m = body()..remove(J.lAnkle)..remove(J.rAnkle);
    final s = c.update(m);
    expect(s.bodyVisible, false);
    expect(c.good, 0);
  });

  /// Yandan görünen, yerde yatan insan; gövde [torso] derece kalkık.
  Map<J, Lm> lying(double torso) {
    final r = torso * 3.14159265 / 180;
    Lm up(double d) => Lm(200 - d * _cos(r), 200 - d * _sin(r));
    return {
      for (final j in J.values)
        j: switch (j) {
          J.nose => up(120),
          J.lShoulder || J.rShoulder => up(90),
          J.lHip || J.rHip => const Lm(200, 200),
          J.lKnee || J.rKnee => const Lm(260, 140),
          _ => const Lm(300, 200),
        }
    };
  }

  test('crunch is measured from the resting pose of each person', () {
    for (final rest in <double>[0, 12]) {
      final c = RepCounter(trackSpecFor('crunch', 'crunch')!);
      for (final a in <double>[0, 0, 8, 20, 20, 20, 8, 0]) {
        c.update(lying(rest + a));
      }
      expect((c.good, c.partial), (1, 0), reason: 'rest $rest');
      for (final a in <double>[0, 6, 10, 6, 0]) {
        c.update(lying(rest + a));
      }
      expect((c.good, c.partial), (1, 1), reason: 'rest $rest');
    }
  });

  /// [l] ve [r]: dirsek açısı, kollar aşağıda başlar.
  Map<J, Lm> arms(double l, double r) {
    Lm wrist(double x, double a) {
      final t = (180 - a) * 3.14159265 / 180;
      // Önkol önce yana, sonra yukarı döner.
      return Lm(x + 40 * _sin(t / 2) * _cos(t / 2) * 2, 80 + 40 * (1 - 2 * _sin(t / 2) * _sin(t / 2)));
    }

    return {
      ...body(),
      J.lElbow: const Lm(80, 80),
      J.rElbow: const Lm(120, 80),
      J.lWrist: wrist(80, l),
      J.rWrist: wrist(120, r),
    };
  }

  test('one arm exercises ignore the idle arm', () {
    final c = RepCounter(trackSpecFor('One_Arm_Dumbbell_Preacher_Curl', 'curl')!);
    // Boştaki kol hep bükük duruyor.
    for (final a in <double>[175, 175, 120, 60, 60, 60, 120, 175]) {
      c.update(arms(a, 50));
    }
    expect((c.good, c.partial), (1, 0));
  });

  test('a form fault must last, one bad frame is not enough', () {
    Map<J, Lm> down(double spread) => body(kneeAngle: 90, kneeSpread: spread);
    int faults(List<double> spreads) {
      final c = RepCounter(trackSpecs['airsquat']!);
      c.update(body());
      for (final s in spreads) {
        c.update(down(s));
      }
      c.update(body());
      return c.partial;
    }

    expect(faults([1, 2, 1, 1]), 0);
    expect(faults([2, 2, 2, 2]), 1);
  });

  test('knee angle uses depth when the camera gives it', () {
    const hip = Lm(100, 100, 1, (0, 0, 0));
    const knee = Lm(100, 110, 1, (0, 0, -.4));
    const ankle = Lm(100, 150, 1, (0, .4, -.4));
    expect(angleAt(hip, knee, ankle), closeTo(180, .1)); // önden bacak düz görünür
    expect(angle3At(hip, knee, ankle), closeTo(90, .1));
  });

  test('native pose frame is decoded', () {
    final v = List<double>.filled(2 + 33 * 6, 0);
    v[0] = 480;
    v[1] = 720;
    v.setRange(2 + 25 * 6, 2 + 26 * 6, [10, 20, .9, .1, .2, .3]);
    final f = PoseFrame.parse(v);
    expect(f.points[J.lKnee]!.x, 10);
    expect(f.points[J.lKnee]!.likelihood, .9);
    expect(f.points[J.lKnee]!.world, (.1, .2, .3));
    expect(PoseFrame.parse([480, 720]).points, isEmpty);
  });
}
