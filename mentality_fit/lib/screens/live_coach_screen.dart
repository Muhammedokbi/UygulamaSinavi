import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:material_ui/material_ui.dart';

import '../data/rep_counter.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/exercise_animation.dart';

const _lmMap = <PoseLandmarkType, J>{
  PoseLandmarkType.nose: J.nose,
  PoseLandmarkType.leftShoulder: J.lShoulder,
  PoseLandmarkType.rightShoulder: J.rShoulder,
  PoseLandmarkType.leftElbow: J.lElbow,
  PoseLandmarkType.rightElbow: J.rElbow,
  PoseLandmarkType.leftWrist: J.lWrist,
  PoseLandmarkType.rightWrist: J.rWrist,
  PoseLandmarkType.leftHip: J.lHip,
  PoseLandmarkType.rightHip: J.rHip,
  PoseLandmarkType.leftKnee: J.lKnee,
  PoseLandmarkType.rightKnee: J.rKnee,
  PoseLandmarkType.leftAnkle: J.lAnkle,
  PoseLandmarkType.rightAnkle: J.rAnkle,
};

const _bones = [
  [J.lShoulder, J.rShoulder],
  [J.lShoulder, J.lElbow],
  [J.lElbow, J.lWrist],
  [J.rShoulder, J.rElbow],
  [J.rElbow, J.rWrist],
  [J.lShoulder, J.lHip],
  [J.rShoulder, J.rHip],
  [J.lHip, J.rHip],
  [J.lHip, J.lKnee],
  [J.lKnee, J.lAnkle],
  [J.rHip, J.rKnee],
  [J.rKnee, J.rAnkle],
];

/// "Birlikte yapalım": kamera vücudu algılar, tekrarları sayar, formu söyler.
class LiveCoachScreen extends StatefulWidget {
  final String initialExerciseId;
  const LiveCoachScreen({super.key, this.initialExerciseId = 'airsquat'});
  @override
  State<LiveCoachScreen> createState() => _LiveCoachScreenState();
}

class _LiveCoachScreenState extends State<LiveCoachScreen> with WidgetsBindingObserver {
  CameraController? _camera;
  CameraDescription? _desc;
  final _detector = PoseDetector(
      options: PoseDetectorOptions(mode: PoseDetectionMode.stream, model: PoseDetectionModel.base));
  bool _busy = false;
  String? _error;

  late String _exerciseId =
      _specOf(widget.initialExerciseId) != null ? widget.initialExerciseId : 'airsquat';
  late RepCounter _counter = RepCounter(_specOf(_exerciseId)!);

  static TrackSpec? _specOf(String id) => trackSpecFor(id, exerciseById(id).pattern);

  /// Üstteki hızlı seçim: açılan hareket ve temel hareketler.
  late final _choices = {
    _exerciseId,
    'airsquat', 'pushup', 'lunge', 'jack', 'crunch', 'bridge', 'curl', 'ohp', 'squat', 'deadlift',
  }.toList();
  RepState? _state;
  Map<J, Lm> _points = const {};
  Size _imageSize = Size.zero;
  int _savedReps = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.inactive) {
      _camera?.dispose();
      _camera = null;
    } else if (s == AppLifecycleState.resumed && _camera == null) {
      _startCamera();
    }
  }

  Future<void> _startCamera() async {
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        setState(() => _error = 'Bu cihazda kamera bulunamadı.');
        return;
      }
      _desc = cams.firstWhere((c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => cams.first);
      final c = CameraController(_desc!, ResolutionPreset.medium,
          enableAudio: false, imageFormatGroup: ImageFormatGroup.nv21);
      await c.initialize();
      await c.startImageStream(_onFrame);
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _camera = c;
        _error = null;
      });
    } on CameraException catch (e) {
      setState(() => _error = e.code == 'CameraAccessDenied'
          ? 'Kamera izni verilmedi. Ayarlardan MENTALITY FIT için kamera iznini aç.'
          : 'Kamera açılamadı (${e.code}).');
    } catch (e) {
      setState(() => _error = 'Kamera açılamadı.');
    }
  }

  InputImageRotation _rotation() {
    final sensor = _desc!.sensorOrientation;
    const orientations = {
      DeviceOrientation.portraitUp: 0,
      DeviceOrientation.landscapeLeft: 90,
      DeviceOrientation.portraitDown: 180,
      DeviceOrientation.landscapeRight: 270,
    };
    var comp = orientations[_camera?.value.deviceOrientation ?? DeviceOrientation.portraitUp] ?? 0;
    comp = _desc!.lensDirection == CameraLensDirection.front
        ? (sensor + comp) % 360
        : (sensor - comp + 360) % 360;
    return InputImageRotationValue.fromRawValue(comp) ?? InputImageRotation.rotation0deg;
  }

  Future<void> _onFrame(CameraImage img) async {
    if (_busy || _desc == null) return;
    _busy = true;
    try {
      final rotation = _rotation();
      final input = InputImage.fromBytes(
        bytes: img.planes.first.bytes,
        metadata: InputImageMetadata(
          size: Size(img.width.toDouble(), img.height.toDouble()),
          rotation: rotation,
          format: InputImageFormat.nv21,
          bytesPerRow: img.planes.first.bytesPerRow,
        ),
      );
      final poses = await _detector.processImage(input);
      final m = <J, Lm>{};
      if (poses.isNotEmpty) {
        for (final e in poses.first.landmarks.entries) {
          final j = _lmMap[e.key];
          if (j != null) m[j] = Lm(e.value.x, e.value.y, e.value.likelihood);
        }
      }
      final upright = rotation == InputImageRotation.rotation90deg ||
          rotation == InputImageRotation.rotation270deg;
      if (!mounted) return;
      setState(() {
        _imageSize = upright
            ? Size(img.height.toDouble(), img.width.toDouble())
            : Size(img.width.toDouble(), img.height.toDouble());
        _points = m;
        _state = _counter.update(m, at: DateTime.now());
      });
    } catch (_) {
      // tek kare kaçırılabilir
    } finally {
      _busy = false;
    }
  }

  void _select(String id) {
    setState(() {
      _exerciseId = id;
      _counter = RepCounter(_specOf(id)!);
      _state = null;
      _savedReps = 0;
    });
  }

  Future<void> _saveSet() async {
    final reps = _counter.good - _savedReps;
    if (reps <= 0) return;
    await StoreScope.of(context).addSet(WorkoutSet(_exerciseId, 0, reps, DateTime.now()));
    _savedReps = _counter.good;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$reps doğru tekrar set olarak kaydedildi, +10 XP')));
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _camera?.dispose();
    _detector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ex = exerciseById(_exerciseId);
    final s = _state;
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: MFColors.ink,
      body: Stack(children: [
        Positioned.fill(child: _preview()),
        // Üst bar
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(8, top + 4, 16, 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [MFColors.ink.withValues(alpha: .85), MFColors.ink.withValues(alpha: 0)],
              ),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                IconButton(
                  tooltip: 'Kapat',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: MFColors.paper),
                ),
                const Text('Birlikte yapalım',
                    style: TextStyle(
                        color: MFColors.paper, fontSize: 18, fontWeight: FontWeight.w900)),
                const Spacer(),
                _Count(value: s?.good ?? 0, label: 'doğru', color: MFColors.blaze),
                const SizedBox(width: 8),
                _Count(value: s?.partial ?? 0, label: 'yanlış', color: MFColors.inkSoft),
              ]),
              const SizedBox(height: 6),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  children: [
                    for (final id in _choices)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(exerciseById(id).name),
                          selected: id == _exerciseId,
                          onSelected: (_) => _select(id),
                          showCheckmark: false,
                          selectedColor: MFColors.blaze,
                          backgroundColor: const Color(0xFF4A3526),
                          side: BorderSide.none,
                          labelStyle: const TextStyle(
                              color: MFColors.paper, fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ),
            ]),
          ),
        ),
        // Alt panel: geri bildirim
        Positioned(
          left: 12,
          right: 12,
          bottom: MediaQuery.paddingOf(context).bottom + 12,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MFColors.cream,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                      color: MFColors.peach, borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.all(4),
                  child: ExerciseAnimation(exerciseId: _exerciseId, strokeScale: 1.1),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ex.name, style: MFText.heading),
                    const SizedBox(height: 2),
                    Text(
                      _error ?? s?.cue ?? _specOf(_exerciseId)!.setup,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: switch (s?.tone) {
                          CueTone.good => const Color(0xFF2F7D32),
                          CueTone.warn => MFColors.ember,
                          _ => MFColors.ink,
                        },
                      ),
                    ),
                  ]),
                ),
              ]),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: s?.progress ?? 0,
                  minHeight: 10,
                  backgroundColor: MFColors.peach,
                  color: (s?.progress ?? 0) >= .95 ? const Color(0xFF2F7D32) : MFColors.blaze,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: (s?.good ?? 0) > _savedReps ? _saveSet : null,
                child: Text((s?.good ?? 0) > _savedReps
                    ? '${(s?.good ?? 0) - _savedReps} tekrarı set olarak kaydet'
                    : 'Doğru tekrarlar burada birikir'),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _preview() {
    final c = _camera;
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.videocam_off_rounded, color: MFColors.apricot, size: 56),
            const SizedBox(height: 12),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: MFColors.paper, fontSize: 16)),
            const SizedBox(height: 16),
            TextButton(
                onPressed: () {
                  setState(() => _error = null);
                  _startCamera();
                },
                child: const Text('Tekrar dene', style: TextStyle(color: MFColors.apricot))),
          ]),
        ),
      );
    }
    if (c == null || !c.value.isInitialized) {
      return const Center(child: CircularProgressIndicator(color: MFColors.blaze));
    }
    final mirror = _desc?.lensDirection == CameraLensDirection.front;
    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: c.value.previewSize!.height,
        height: c.value.previewSize!.width,
        child: Stack(fit: StackFit.expand, children: [
          CameraPreview(c),
          CustomPaint(
            painter: _SkeletonPainter(
              points: _points,
              imageSize: _imageSize,
              mirror: mirror,
              good: (_state?.progress ?? 0) >= .95,
              faults: _state?.faults ?? const {},
            ),
          ),
        ]),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  final int value;
  final String label;
  final Color color;
  const _Count({required this.value, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          Text('$value',
              style: const TextStyle(
                  color: MFColors.paper, fontSize: 22, height: 1, fontWeight: FontWeight.w900)),
          Text(label,
              style: const TextStyle(
                  color: MFColors.paper, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _SkeletonPainter extends CustomPainter {
  final Map<J, Lm> points;
  final Size imageSize;
  final bool mirror;
  final bool good;
  final Set<J> faults;
  _SkeletonPainter(
      {required this.points,
      required this.imageSize,
      required this.mirror,
      required this.good,
      required this.faults});

  @override
  void paint(Canvas canvas, Size size) {
    if (imageSize == Size.zero || points.isEmpty) return;
    Offset map(Lm l) {
      var x = l.x * size.width / imageSize.width;
      if (mirror) x = size.width - x;
      return Offset(x, l.y * size.height / imageSize.height);
    }

    final bone = Paint()
      ..color = good ? const Color(0xFF4CAF50) : MFColors.blaze
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final fault = Paint()
      ..color = const Color(0xFFE53935)
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round;
    for (final b in _bones) {
      final a = points[b[0]], c = points[b[1]];
      if (a == null || c == null || a.likelihood < .5 || c.likelihood < .5) continue;
      final wrong = faults.contains(b[0]) && faults.contains(b[1]);
      canvas.drawLine(map(a), map(c), wrong ? fault : bone);
    }
    final dot = Paint()..color = MFColors.paper;
    for (final p in points.values) {
      if (p.likelihood < .5) continue;
      canvas.drawCircle(map(p), 7, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _SkeletonPainter old) => true;
}
