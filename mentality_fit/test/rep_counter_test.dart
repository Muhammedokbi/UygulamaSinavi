import 'package:flutter_test/flutter_test.dart';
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
}
