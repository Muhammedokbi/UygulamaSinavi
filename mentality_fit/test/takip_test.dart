import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mentality_fit/data/oto_takip.dart';
import 'package:mentality_fit/data/rep_counter.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/hareket/bilgi.dart';

/// Karakterin eklem yerleri (hareket/noktalar.js): her harekette bir tekrarın kareleri.
final _veri = jsonDecode(File('test/veri/noktalar.json').readAsStringSync()) as Map<String, dynamic>;

/// [faz] 0-1 arası; [genlik] 1'den küçükse hareket yarım kalır.
Map<J, Lm> kare(String ad, double faz, {double genlik = 1, math.Random? titreme}) {
  final k = (_veri[ad] as Map)['k'] as List;
  final x = faz * k.length, i = x.floor(), t = x - i;
  final a = k[i % k.length] as List, b = k[(i + 1) % k.length] as List, ilk = k[0] as List;
  double v(int n) {
    final y = (a[n] as num) * (1 - t) + (b[n] as num) * t;
    return (ilk[n] + (y - (ilk[n] as num)) * genlik +
            (titreme == null ? 0 : (titreme.nextDouble() - .5) * 3)) / 100;
  }

  return {
    for (final (n, j) in J.values.indexed)
      j: Lm(300 + v(n * 3) * 200, 400 + v(n * 3 + 1) * 200, .9, (v(n * 3), v(n * 3 + 1), v(n * 3 + 2)))
  };
}

(int, int) say(Sayac c, String ad, {int tekrar = 5, double genlik = 1, bool titre = true}) {
  final r = math.Random(4);
  final cift = ((_veri[ad] as Map)['k'] as List).length == 24;
  var at = DateTime(2026);
  for (var i = 0; i < tekrar * 45 + 6; i++) {
    c.update(kare(ad, i / 45 / (cift ? 2 : 1), genlik: genlik, titreme: titre ? r : null), at: at);
    at = at.add(const Duration(milliseconds: 66));
  }
  return (c.good, c.partial);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadExerciseCatalog);

  test('Bütün hareketler kamerayla izlenir; karakterin tekrarları sayılır', () {
    var elle = 0, oto = 0, sure = 0;
    final sorun = <String>[];
    final bakilan = <String>{};
    for (final e in exerciseCatalog) {
      final t = kameraTakibi(e), ad = karakterOf(e)!.ad;
      final c = t.yap();
      if (t.ayrinti) {
        elle++;
        continue;
      }
      if (c.sureli) {
        sure++;
        continue;
      }
      oto++;
      if (ozelTarifli(e.id)) continue;
      if (!bakilan.add('$ad ${(c as RepCounter).spec.side}')) continue;
      final (iyi, kotu) = say(c, ad);
      // Sağ sol ayrı sayılan hareketlerde bir turda iki tekrar vardır.
      if (iyi < 4 || iyi > 11 || kotu > 1) sorun.add('${e.id} ($ad): $iyi doğru, $kotu yanlış');
      final (yarim, _) = say(t.yap(), ad, genlik: .3);
      if (yarim > 0) sorun.add('${e.id} ($ad): yarım hareketi $yarim kez saydı');
    }
    // ignore: avoid_print
    print('elle $elle, karakterle $oto, süre $sure');
    expect(sorun, isEmpty, reason: sorun.join('\n'));
    expect(elle + oto + sure, exerciseCatalog.length);
  });

  test('Sabit kalması gereken eklem oynarsa söyler', () {
    final e = exerciseCatalog.firstWhere((e) => karakterOf(e)?.ad == 'skull-d' && !kameraTakibi(e).yap().sureli);
    final c = kameraTakibi(e).yap();
    var at = DateTime(2026);
    RepState? s;
    for (var i = 0; i < 45; i++) {
      final faz = i / 45, m = kare('skull-d', faz);
      // Gövde ileri geri sallanıyor: dizler gövdeye doğru gelir.
      final k = math.sin(faz * math.pi) * .8;
      for (final j in [J.lKnee, J.rKnee, J.lAnkle, J.rAnkle]) {
        final w = m[j]!.world!;
        m[j] = Lm(m[j]!.x, m[j]!.y, .9, (w.$1, w.$2 - k * 2, w.$3 + k * .5));
      }
      s = c.update(m, at: at);
      at = at.add(const Duration(milliseconds: 66));
    }
    expect(c.good, 0, reason: s!.cue);
    expect(c.partial, 1);
  });

  test('Süre sayacı: duruşta kıpırdamadıkça, koşuda hareket ettikçe sayar', () {
    Map<J, Lm> koy(String ad, double faz) => kare(ad, faz);
    var at = DateTime(2026);
    int isle(SureSayaci c, String ad, double Function(int) faz, int kareSay) {
      for (var i = 0; i < kareSay; i++) {
        c.update(koy(ad, faz(i)), at: at);
        at = at.add(const Duration(milliseconds: 100));
      }
      return c.good;
    }

    final durus = SureSayaci(hareketli: false);
    expect(isle(durus, 'childpose', (_) => 0, 101), inInclusiveRange(9, 10));
    final once = durus.good;
    expect(isle(durus, 'burpee', (i) => i / 15, 50), lessThanOrEqualTo(once + 2));
    final kosu = SureSayaci(hareketli: true);
    expect(isle(kosu, 'run', (_) => 0, 50), 0);
    expect(isle(kosu, 'run', (i) => i / 8, 100), inInclusiveRange(7, 10));
    // Kadrajdan çıkınca süre durur.
    final simdi = kosu.good;
    for (var i = 0; i < 30; i++) {
      kosu.update(const {}, at: at = at.add(const Duration(milliseconds: 100)));
    }
    expect(kosu.good, simdi);
  });
}
