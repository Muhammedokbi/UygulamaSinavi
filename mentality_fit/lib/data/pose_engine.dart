import 'dart:typed_data' show Float64List;

import 'package:flutter/services.dart';

import 'rep_counter.dart';

/// MediaPipe'ın 33 noktasından kullandıklarımız.
const _index = <J, int>{
  J.nose: 0,
  J.lShoulder: 11,
  J.rShoulder: 12,
  J.lElbow: 13,
  J.rElbow: 14,
  J.lWrist: 15,
  J.rWrist: 16,
  J.lHip: 23,
  J.rHip: 24,
  J.lKnee: 25,
  J.rKnee: 26,
  J.lAnkle: 27,
  J.rAnkle: 28,
  J.lIndex: 19,
  J.rIndex: 20,
  J.lFoot: 31,
  J.rFoot: 32,
};

class PoseFrame {
  final Size imageSize; // dik çevrilmiş kare
  final Map<J, Lm> points; // kimse görünmüyorsa boş
  const PoseFrame(this.imageSize, this.points);

  /// [genişlik, yükseklik, sonra nokta başına x, y, görünürlük, 3B x, y, z]
  factory PoseFrame.parse(List<double> v) => PoseFrame(Size(v[0], v[1]), {
        if (v.length > 2)
          for (final e in _index.entries)
            e.key: Lm(
              v[2 + e.value * 6],
              v[3 + e.value * 6],
              v[4 + e.value * 6],
              (v[5 + e.value * 6], v[6 + e.value * 6], v[7 + e.value * 6]),
            ),
      });
}

/// Telefonun içinde çalışan vücut takibi (MediaPipe Pose Landmarker, PoseBridge.kt).
class PoseEngine {
  static const _channel = MethodChannel('mentality_fit/pose');

  Future<PoseFrame> detect(Uint8List nv21,
      {required int width, required int height, required int stride, required int rotation}) async {
    final v = await _channel.invokeMethod<Float64List>('detect', {
      'bytes': nv21,
      'width': width,
      'height': height,
      'stride': stride,
      'rotation': rotation,
    });
    return PoseFrame.parse(v!);
  }

  Future<void> close() => _channel.invokeMethod<void>('stop');
}
