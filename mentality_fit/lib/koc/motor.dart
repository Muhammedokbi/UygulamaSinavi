import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:llamadart/llamadart.dart';

import '../data/sohbet.dart';

/// Bilge'nin telefondaki hali: TÜBİTAK Bilge 9B'nin sohbet için eğitilmiş
/// sürümü (OpenZeka), sıkıştırılmış GGUF. APK'ya sığmadığı için bir kez iner.
const bilgeLisans = 'https://bilge.gov.tr/license';

enum ModelDurumu {
  bilinmiyor,
  uygunDegil, // bellek yetersiz ya da Android değil
  yok,
  iniyor,
  bekliyor, // Wi-Fi bekleniyor
  denetleniyor,
  hazir,
}

/// Modelin inişini izler ve cevapları telefonun içinde üretir.
class KocMotoru extends ChangeNotifier with WidgetsBindingObserver {
  static const _kanal = MethodChannel('mentality_fit/model');

  ModelDurumu durum = ModelDurumu.bilinmiyor;

  /// İnen ve toplam bayt; toplam bilinmiyorsa 0.
  int inen = 0, toplam = 0;
  String? hata;

  Timer? _saat;
  LlamaEngine? _motor;
  String? _yol;
  bool uretiyor = false;
  bool _dur = false;

  KocMotoru() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saat?.cancel();
    _saat = null;
    unawaited(_birak());
    super.dispose();
  }

  /// Bellek daraldığında model bırakılır; sonraki soruda yeniden açılır.
  @override
  void didHaveMemoryPressure() {
    if (!uretiyor) unawaited(_birak());
  }

  Future<void> _birak() async {
    final m = _motor;
    _motor = null;
    await m?.dispose();
  }

  Future<void> yenile() async {
    Map<String, Object?>? m;
    try {
      m = await _kanal.invokeMapMethod<String, Object?>('status');
    } on MissingPluginException {
      m = null;
    } on PlatformException catch (e) {
      hata = 'Model durumu okunamadı.';
      debugPrint('Model durumu: $e');
    }
    durum = ModelDurumu.values.asNameMap()[m?['durum']] ?? ModelDurumu.uygunDegil;
    inen = (m?['inen'] as int?) ?? 0;
    toplam = (m?['toplam'] as int?) ?? 0;
    _yol = m?['yol'] as String?;
    if (m?['hata'] case final String h) hata = h;
    final suruyor = durum == ModelDurumu.iniyor ||
        durum == ModelDurumu.bekliyor ||
        durum == ModelDurumu.denetleniyor;
    if (!suruyor) {
      _saat?.cancel();
      _saat = null;
    } else if (hasListeners) {
      _saat ??= Timer.periodic(const Duration(seconds: 2), (_) => yenile());
    }
    if (hasListeners) notifyListeners();
  }

  Future<void> _cagir(String is_) async {
    hata = null;
    try {
      await _kanal.invokeMethod<void>(is_);
    } on PlatformException catch (e) {
      hata = e.message;
    }
    await yenile();
  }

  Future<void> indir() => _cagir('start');
  Future<void> vazgec() => _cagir('cancel');
  Future<void> sil() async {
    durdur();
    await _birak();
    await _cagir('delete');
  }

  Future<void> lisansiAc() async {
    try {
      await _kanal.invokeMethod<void>('license');
    } catch (e) {
      debugPrint('Lisans sayfası açılamadı: $e');
    }
  }

  void durdur() {
    _dur = true;
    _motor?.cancelGeneration();
  }

  /// Cevabı yazıldıkça verir; her değer o ana kadarki metnin tamamıdır.
  Stream<String> sor(String yonerge, List<KocMesaji> gecmis) async* {
    uretiyor = true;
    _dur = false;
    try {
      final m = _motor ??= await motorAc(_yol!);
      if (_dur) return;
      yield* cevapla(m, yonerge, gecmis);
    } catch (_) {
      // Yarım kalan motor sonraki soruyu da bozmasın.
      await _birak();
      rethrow;
    } finally {
      uretiyor = false;
    }
  }
}

Future<LlamaEngine> motorAc(String yol) => LlamaEngine.load(
    LlamaModel(ModelSource.path(yol)),
    params: const ModelParams(contextSize: 2560, gpuLayers: 0));

/// Sohbetin son mesajlarıyla modele sorar.
Stream<String> cevapla(LlamaEngine m, String yonerge, List<KocMesaji> gecmis) async* {
  final metin = StringBuffer();
  await for (final c in m.create([
    LlamaChatMessage.fromText(role: LlamaChatRole.system, text: yonerge),
    for (final k in sonMesajlar(gecmis))
      LlamaChatMessage.fromText(
          role: k.benden ? LlamaChatRole.user : LlamaChatRole.assistant, text: k.metin),
  ],
      enableThinking: false,
      params: const GenerationParams(maxTokens: 400, temp: 0.2, topP: 0.9, penalty: 1.0))) {
    metin.write(c.text);
    yield metin.toString().trimLeft();
  }
}

/// Modele giden geçmiş: sondan en çok beş mesaj, kullanıcı mesajıyla başlar.
List<KocMesaji> sonMesajlar(List<KocMesaji> g) {
  final son = g.sublist(g.length > 5 ? g.length - 5 : 0);
  final ilk = son.indexWhere((k) => k.benden);
  return [
    for (final k in son.sublist(ilk < 0 ? 0 : ilk))
      k.metin.length <= 700 ? k : KocMesaji(k.metin.substring(0, 700), benden: k.benden)
  ];
}
