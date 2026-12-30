import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../widgets/exercise_animation.dart';
import 'bilgi.dart';

/// 3D karaktere verilen komutlar; sahne hazır olana kadar etkisizdir.
class KarakterKumandasi extends ChangeNotifier {
  WebViewController? _web;
  bool _hazir = false;
  bool get hazir => _hazir;

  void _bagla(WebViewController? web, bool hazir) {
    _web = web;
    _hazir = hazir;
    notifyListeners();
  }

  void _js(String kod) {
    if (_hazir) _web?.runJavaScript(kod);
  }

  void oynat(bool on) => _js('MF.oynat($on)');
  void bak(String yon) => _js("MF.bak('$yon')");
  void hiz(double h) => _js('MF.hiz($h)');

  /// Sık hatayı gösterir; null doğru harekete döner.
  void hata(int? i) => _js('MF.hata($i)');
}

/// Parmakla döndürülebilen 3D karakter. Sahne açılana kadar ya da telefon
/// 3D'yi açamazsa aynı hareketin resmi oynar.
class CanliKarakter extends StatefulWidget {
  const CanliKarakter({
    super.key,
    required this.exerciseId,
    required this.bilgi,
    required this.kadin,
    required this.zemin,
    required this.kumanda,
    required this.playing,
  });

  final String exerciseId;
  final KarakterBilgisi bilgi;
  final bool kadin, playing;
  final Color zemin;
  final KarakterKumandasi kumanda;

  @override
  State<CanliKarakter> createState() => _CanliKarakterState();
}

class _CanliKarakterState extends State<CanliKarakter> {
  WebViewController? _web;
  bool _hazir = false;

  @override
  void initState() {
    super.initState();
    if (defaultTargetPlatform != TargetPlatform.android || WebViewPlatform.instance == null) return;
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(widget.zemin)
      ..addJavaScriptChannel('Hareket', onMessageReceived: (m) => _haber(m.message))
      ..loadFlutterAsset('assets/hareket/index.html');
  }

  void _haber(String m) {
    if (!mounted) return;
    if (m == 'kuruldu') {
      final renk = '#${(widget.zemin.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
      _web!.runJavaScript("MF.ac('${widget.bilgi.ad}','${widget.kadin ? 'f' : 'm'}','$renk')");
    } else if (m == 'hazir') {
      setState(() => _hazir = true);
      widget.kumanda._bagla(_web, true);
      widget.kumanda.oynat(widget.playing);
    } else {
      setState(() => _web = null);
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        children: [
          if (_web != null)
            WebViewWidget(
              controller: _web!,
              // Yana sürüklemek karakteri döndürür, yukarı aşağı sayfayı kaydırır.
              gestureRecognizers: {
                Factory<HorizontalDragGestureRecognizer>(HorizontalDragGestureRecognizer.new),
              },
            ),
          if (!_hazir)
            ColoredBox(
              color: widget.zemin,
              child: ExerciseAnimation(exerciseId: widget.exerciseId, playing: widget.playing),
            ),
        ],
      );
}
