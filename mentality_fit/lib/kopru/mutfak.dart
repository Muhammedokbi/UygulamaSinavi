import 'package:shared_preferences/shared_preferences.dart';

import '../data/store.dart' show AppStore;
import '../kamera/malzeme.dart';
import '../tarif_kutusu/models.dart';
import '../tarif_kutusu/tarif_kutusu.dart' show defterde;

/// Kamera bölümünün Yemek bölümündeki dolaba ve tariflere eriştiği yer.
class Mutfak {
  final Book book;
  final SharedPreferences _prefs;
  final String _owner;
  final MalzemeBulucu bulucu;
  Mutfak._(this.book, this._prefs, this._owner, this.bulucu);

  static Future<(Book, MalzemeBulucu)>? _kitap;
  static Future<(Book, MalzemeBulucu)> _yukle() async {
    final b = await Book.load();
    return (b, MalzemeBulucu({for (final f in b.foods.keys) f: b.label(f)}));
  }

  static Future<Mutfak> ac(AppStore store) async {
    final (book, bulucu) = await (_kitap ??= _yukle());
    return Mutfak._(book, await SharedPreferences.getInstance(), store.ownerId, bulucu);
  }

  Future<Set<String>> dolap() => defterde(_prefs, _owner, (s) => {...s.available});
  Future<void> koy(Set<String> malzemeler) =>
      defterde(_prefs, _owner, (s) => s.stock(malzemeler));

  /// Dolaptakilerle yapılabilenler, eksiği az olan önce: (tarif, eksikler).
  Future<List<(Recipe, List<String>)>> tarifler({int enCok = 6}) =>
      defterde(_prefs, _owner, (s) => [
            for (final r in book.matches(s.available).where(s.recommends).take(enCok))
              (r, [for (final f in r.missing(s.available)) book.label(f)]),
          ]);
}
