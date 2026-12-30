import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/store.dart' as spor;
import '../kamera/dolap_ekrani.dart';
import '../screens/compose_screen.dart';
import '../tarif_kutusu/baglanti.dart';

/// Spor kayıtlarını Yemek bölümüne bağlayan köprü.
class SporYemekKoprusu implements SporBaglantisi {
  final spor.AppStore store;
  const SporYemekKoprusu(this.store);

  @override
  String? get name => store.body?.name;
  @override
  int get kcalToday => store.kcalToday;
  @override
  int get proteinToday => store.proteinToday;
  @override
  int get kcalGoal => store.targets?.calories ?? 0;
  @override
  int get proteinGoal => store.targets?.proteinGrams ?? 0;
  @override
  bool get wantsFatLoss => store.body?.wantsFatLoss ?? false;
  @override
  bool get wantsGain => store.body?.wantsGain ?? false;

  @override
  Future<void> ate(String name, int kcal, int protein) =>
      store.addMeal(spor.MealEntry(name, kcal, protein, DateTime.now()));

  @override
  Future<void> scanFridge(BuildContext context) =>
      Navigator.of(context, rootNavigator: true)
          .push(MaterialPageRoute<void>(builder: (_) => const DolapEkrani()));

  @override
  Future<void> share(BuildContext context,
      {required String name,
      required List<(String, String)> facts,
      required String photo,
      required String credit}) async {
    final bytes = (await rootBundle.load(photo)).buffer.asUint8List();
    if (!context.mounted) return;
    await shareToMedia(context,
        tag: 'yemek',
        text: '$name yaptım, çok beğendim.',
        stats: facts,
        photos: [bytes],
        credit: credit);
  }

  @override
  void addListener(VoidCallback listener) => store.addListener(listener);
  @override
  void removeListener(VoidCallback listener) => store.removeListener(listener);
}

/// Misafirin tarif defterini (favori, dolap, notlar) yeni açılan hesaba taşır.
Future<void> moveGuestKitchen(String accountId) async {
  final p = await SharedPreferences.getInstance();
  final data = p.getString('tarifkutusu.v1');
  if (data != null) {
    if (!await p.setString('tarifkutusu.user.$accountId', data)) return;
    await p.remove('tarifkutusu.v1');
  }
  if (p.getBool('tarifkutusu.welcome') ?? false) {
    await p.setBool('tarifkutusu.welcome.$accountId', true);
    await p.remove('tarifkutusu.welcome');
  }
}
