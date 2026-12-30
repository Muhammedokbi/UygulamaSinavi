import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/store.dart' as spor;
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
