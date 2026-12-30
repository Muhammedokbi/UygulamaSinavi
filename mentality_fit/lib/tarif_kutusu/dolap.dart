part of 'tarif_kutusu.dart';

/// Açılması istenen tarifin kimliği; Yemek bölümü tarifi açınca boşalır.
final acilacakTarif = ValueNotifier<String?>(null);

/// Seçili tarif defteriyle bir iş yapar. Yemek bölümü açıksa ekrandaki defteri
/// kullanır; ayrı bir kopya yazılsaydı ekrandaki eski hali onu ezerdi.
Future<T> defterde<T>(
  SharedPreferences prefs,
  String owner,
  T Function(AppStore s) yap,
) async {
  final acik = _HouseholdState.acik;
  if (acik != null && acik.mounted && acik.owner == owner) {
    final sonuc = yap(acik.store);
    await acik.store.flush();
    return sonuc;
  }
  final ana = owner.isEmpty ? AppStore.primary : owner;
  final secili = prefs.getString(
    owner.isEmpty ? 'tarifkutusu.current' : 'tarifkutusu.current.$owner',
  );
  final s = AppStore(
    prefs,
    profileId: secili != null && prefs.containsKey('tarifkutusu.user.$secili')
        ? secili
        : ana,
  );
  final sonuc = yap(s);
  await s.flush();
  s.dispose();
  return sonuc;
}
