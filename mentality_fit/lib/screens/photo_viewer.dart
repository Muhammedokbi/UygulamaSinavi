import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Fotoğrafları tam ekran açar: kaydırarak geçilir, iki parmakla ya da çift
/// dokunuşla yakınlaştırılır.
Future<void> showPhotos(BuildContext context, List<ImageProvider> images, int first) =>
    Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        fullscreenDialog: true, builder: (_) => _Viewer(images: images, first: first)));

class _Viewer extends StatefulWidget {
  final List<ImageProvider> images;
  final int first;
  const _Viewer({required this.images, required this.first});
  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late final _pages = PageController(initialPage: widget.first);
  late int _index = widget.first;
  final _zoom = TransformationController();
  Offset _tapAt = Offset.zero;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(() {
      final z = _zoom.value.getMaxScaleOnAxis() > 1.01;
      if (z != _zoomed) setState(() => _zoomed = z);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    const scale = 2.5;
    _zoom.value = _zoomed
        ? Matrix4.identity()
        : (Matrix4.identity()
          ..translateByDouble(-_tapAt.dx * (scale - 1), -_tapAt.dy * (scale - 1), 0, 1)
          ..scaleByDouble(scale, scale, 1, 1));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: MFDark.bg,
        appBar: AppBar(
          backgroundColor: MFDark.bg,
          foregroundColor: MFDark.text,
          leading: const CloseButton(color: MFDark.text),
          title: widget.images.length == 1
              ? null
              : Text('${_index + 1} / ${widget.images.length}',
                  style: const TextStyle(color: MFDark.text, fontSize: 16)),
        ),
        body: PageView.builder(
          controller: _pages,
          // Yakınken parmak sayfayı değil fotoğrafı kaydırır.
          physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
          onPageChanged: (i) => setState(() {
            _index = i;
            _zoom.value = Matrix4.identity();
          }),
          itemCount: widget.images.length,
          itemBuilder: (_, i) => GestureDetector(
            onDoubleTapDown: (d) => _tapAt = d.localPosition,
            onDoubleTap: _toggleZoom,
            child: InteractiveViewer(
              transformationController: i == _index ? _zoom : null,
              maxScale: 5,
              child: SizedBox.expand(
                child: Image(
                  image: widget.images[i],
                  fit: BoxFit.contain,
                  semanticLabel: 'Fotoğraf ${i + 1}',
                  errorBuilder: (_, _, _) => const Center(
                      child: Text('Fotoğraf açılamadı.',
                          style: TextStyle(color: MFDark.textSoft))),
                ),
              ),
            ),
          ),
        ),
      );
}
