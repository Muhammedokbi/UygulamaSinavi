import 'dart:async';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/store.dart';
import '../hareket/ar_hesap.dart';
import '../hareket/bilgi.dart';
import '../theme.dart';

const _kanal = MethodChannel('mentality_fit/ar');

/// Karakteri odada gösterir: telefon destekliyorsa ARCore ekranı,
/// değilse kamera görüntüsü üstünde aynı karakter.
Future<void> odandaGoster(BuildContext context, Exercise e, KarakterBilgisi bilgi) async {
  final kadin = StoreScope.of(context).body?.sex == 'Kadın';
  final messenger = ScaffoldMessenger.of(context);
  String? sonuc;
  try {
    sonuc = await _kanal.invokeMethod<String>('ac', {'ad': e.name, 'hareket': bilgi.ad, 'kadin': kadin});
  } catch (_) {}
  if (sonuc == 'izin') {
    messenger.showSnackBar(const SnackBar(content: Text('Karakteri odanda göstermek için kamera izni gerekiyor.')));
  } else if (sonuc != 'tamam' && context.mounted) {
    await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
        builder: (_) => ArScreen(ad: e.name, bilgi: bilgi, kadin: kadin)));
  }
}

class ArScreen extends StatefulWidget {
  const ArScreen({super.key, required this.ad, required this.bilgi, required this.kadin});
  final String ad;
  final KarakterBilgisi bilgi;
  final bool kadin;

  @override
  State<ArScreen> createState() => _ArScreenState();
}

class _ArScreenState extends State<ArScreen> with WidgetsBindingObserver {
  CameraController? _camera;
  WebViewController? _web;
  StreamSubscription<dynamic>? _yon;
  ArHesap? _hesap;
  double _gorus = 65;
  bool _hazir = false, _mesgul = false, _kondu = false, _yavas = false;
  String? _sorun;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    unawaited(_baslat());
  }

  Future<void> _baslat() async {
    await _kamerayiAc();
    if (!mounted || _sorun != null) return;
    try {
      _gorus = await _kanal.invokeMethod<double>('gorus') ?? 65;
    } catch (_) {}
    if (!mounted) return;
    _yon = const EventChannel('mentality_fit/yon').receiveBroadcastStream().listen(_yonGeldi,
        onError: (_) => setState(() => _sorun = 'Bu telefonda yön algılayıcısı yok.'));
    final web = WebViewController();
    await web.setJavaScriptMode(JavaScriptMode.unrestricted);
    await web.setBackgroundColor(Colors.transparent);
    await web.addJavaScriptChannel('Hareket', onMessageReceived: (m) => _haber(m.message));
    await web.loadRequest(Uri.parse('file:///android_asset/flutter_assets/assets/hareket/index.html#ar'));
    if (mounted) setState(() => _web = web);
  }

  Future<void> _kamerayiAc() async {
    CameraController? c;
    try {
      final hepsi = await availableCameras();
      final arka = hepsi.firstWhere((k) => k.lensDirection == CameraLensDirection.back, orElse: () => hepsi.first);
      c = CameraController(arka, ResolutionPreset.high, enableAudio: false);
      await c.initialize();
      if (!mounted) return await c.dispose();
      setState(() => _camera = c);
    } catch (e) {
      await c?.dispose();
      if (mounted) {
        setState(() => _sorun = e is CameraException && e.code.contains('Denied')
            ? 'Kamera izni kapalı. Telefon ayarlarından MENTALITY FIT için aç.'
            : 'Kamera açılamadı.');
      }
    }
  }

  void _haber(String m) {
    if (!mounted) return;
    if (m == 'kuruldu') {
      _web?.runJavaScript("MF.ac('${widget.bilgi.ad}','${widget.kadin ? 'f' : 'm'}','#383838')");
    } else if (m == 'hazir') {
      _hazir = true;
    } else if (m == 'hata') {
      setState(() => _sorun = 'Bu telefon 3D karakteri gösteremiyor.');
    } else if (m.startsWith('dokun,')) {
      final p = m.split(',').skip(1).map(double.tryParse).toList();
      if (p.length == 2 && p[0] != null && p[1] != null) _hesap?.yerlestir(p[0]!, p[1]!);
    }
  }

  Future<void> _yonGeldi(dynamic r) async {
    final boyut = MediaQuery.sizeOf(context);
    final h = _hesap ??= ArHesap(dikGorus: _gorus * math.pi / 180, oran: boyut.width / boyut.height);
    h.dondur((r as List).cast<double>());
    if (!_hazir || _mesgul || !mounted) return;
    if (!_kondu) {
      h.yerlestir(.5, .62);
      setState(() => _kondu = true);
    }
    // Bir kare bitmeden yenisi gönderilmez.
    _mesgul = true;
    try {
      await _web?.runJavaScript(h.js);
    } catch (_) {}
    _mesgul = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused) {
      final c = _camera;
      setState(() => _camera = null);
      c?.dispose();
    } else if (s == AppLifecycleState.resumed && _camera == null && _sorun == null && _web != null) {
      _kamerayiAc();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SystemChrome.setPreferredOrientations(const []);
    _yon?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _camera;
    Widget dugme(String t, VoidCallback f) => FilledButton(
        style: FilledButton.styleFrom(
            backgroundColor: Colors.black.withValues(alpha: .7),
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 48)),
        onPressed: f,
        child: Text(t));
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        if (c != null)
          FittedBox(
            fit: BoxFit.cover,
            clipBehavior: Clip.hardEdge,
            child: SizedBox(
                width: c.value.previewSize!.height,
                height: c.value.previewSize!.width,
                child: CameraPreview(c)),
          ),
        if (_web != null && _sorun == null) WebViewWidget(controller: _web!),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Row(children: [
                dugme('Kapat', () => Navigator.pop(context)),
                Expanded(
                    child: Text(widget.ad,
                        textAlign: TextAlign.center,
                        style: MFText.heading.copyWith(color: Colors.white))),
                dugme(_yavas ? 'Normal hız' : 'Yavaş çekim', () {
                  setState(() => _yavas = !_yavas);
                  _web?.runJavaScript('MF.hiz(${_yavas ? .4 : 1})');
                }),
              ]),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .7), borderRadius: BorderRadius.circular(24)),
                child: Text(
                    _sorun ??
                        (_kondu
                            ? 'Yere dokun: taşı. Sürükle: döndür. İki parmak: boy'
                            : 'Karakter geliyor'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16)),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
