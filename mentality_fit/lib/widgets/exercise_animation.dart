import 'package:material_ui/material_ui.dart';

import '../data/store.dart' show exerciseById;
import '../hareket/bilgi.dart';

/// Hareketi yapan karakterin küçük, döngülü resmi. Döndürülebilen hali
/// hareket sayfasında (lib/hareket/canli_karakter.dart).
class ExerciseAnimation extends StatefulWidget {
  final String exerciseId;
  final bool playing;
  const ExerciseAnimation({super.key, required this.exerciseId, this.playing = true});

  @override
  State<ExerciseAnimation> createState() => _ExerciseAnimationState();
}

class _ExerciseAnimationState extends State<ExerciseAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);
  ImageStream? _stream;
  ImageInfo? _image;
  String? _asset;
  late final _listener = ImageStreamListener((info, _) {
    setState(() {
      _image?.dispose();
      _image = info;
    });
  }, onError: (_, _) {});

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant ExerciseAnimation old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final bilgi = karakterOf(exerciseById(widget.exerciseId));
    if (bilgi?.resim != _asset) {
      _asset = bilgi?.resim;
      _stream?.removeListener(_listener);
      _stream = null;
      if (bilgi != null) {
        _c.duration = bilgi.sure;
        _stream = AssetImage(bilgi.resim).resolve(createLocalImageConfiguration(context))
          ..addListener(_listener);
      }
    }
    if (widget.playing && bilgi != null && !MediaQuery.disableAnimationsOf(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
      _c.value = 0.42; // hareketin en zorlu anı
    }
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _image?.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _StripPainter(_c, _image));
}

/// Yan yana dizili kare resimleri sırayla çizer, komşu kareleri birbirine eritir.
class _StripPainter extends CustomPainter {
  _StripPainter(this.t, this.image) : super(repaint: t);
  final Animation<double> t;
  final ImageInfo? image;

  @override
  void paint(Canvas canvas, Size size) {
    final img = image?.image;
    if (img == null) return;
    final side = img.height.toDouble();
    final count = img.width ~/ img.height;
    final to = Alignment.center.inscribe(Size.square(size.shortestSide), Offset.zero & size);
    void frame(int i, double alpha) => canvas.drawImageRect(
        img,
        Rect.fromLTWH((i % count) * side, 0, side, side),
        to,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, alpha));
    final at = t.value * count, i = at.floor(), mix = at - i;
    frame(i, 1);
    if (t.isAnimating && mix > 0.05) frame(i + 1, mix);
  }

  @override
  bool shouldRepaint(_StripPainter old) => old.image != image;
}
