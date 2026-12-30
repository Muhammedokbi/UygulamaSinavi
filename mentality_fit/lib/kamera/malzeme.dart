import '../data/topluluk.dart' show foldTr;

/// Paket, fiş ve model yazılarındaki kelimeler -> Yemek bölümündeki dolabın
/// malzemesi (recipes.json içindeki ad). Türkçe adlar ayrıca kendiliğinden aranır.
const _takma = <String, String>{
  'yumurta': 'Egg', 'haslanmis yumurta': 'Egg', 'domates': 'Tomato', 'dom': 'Tomato', 'salkim domates': 'Tomato', //
  'sogan': 'Onion', 'kuru sogan': 'Onion', 'patates': 'Potato', 'patates kizartmasi': 'Potato', 'biber': 'Pepper',
  'sivri biber': 'Pepper', 'carliston': 'Pepper', 'kapya': 'RedPepper', 'dolmalik': 'Bell', 'kiyma': 'Beef',
  'dana kiyma': 'Beef', 'kofte': 'Beef', 'biftek': 'Steak', 'kusbasi': 'Steak', 'bonfile': 'Steak', 'antrikot': 'Steak',
  'tavuk': 'Chicken', 'pilic': 'Chicken', 'tavuk gogsu': 'Chicken', 'tavuk gogsu pismis': 'Chicken', 'but': 'Chicken',
  'hindi': 'Turkey', 'kuzu': 'Lamb', 'somon': 'Salmon', 'ton': 'Tuna', 'ton baligi': 'Tuna', 'hamsi': 'Anchovy',
  'karides': 'Shrimp', 'sut': 'Milk', 'sutu': 'Milk', 'yogurt': 'Yogurt', 'yog': 'Yogurt', 'suzme yogurt': 'Strained',
  'kefir': 'Kefir', 'peynir': 'Feta', 'beyaz peynir': 'Feta', 'b peynir': 'Feta', 'kasar': 'Kashar', 'lor': 'Ricotta',
  'labne': 'Labneh', 'krem peynir': 'CreamCheese', 'krema': 'Cream', 'tereyag': 'Butter', 'tereyagi': 'Butter',
  'zeytinyagi': 'Oil', 'zeytinyag': 'Oil', 'z yagi': 'Oil', 'aycicek yagi': 'Sunflower', 'aycicek': 'Sunflower',
  'zeytin': 'Olive', 'ekmek': 'Bread', 'ekmegi': 'Bread', 'tost ekmegi': 'Bread', 'un': 'Flour', 'bugday unu': 'Flour',
  'pirinc': 'Rice', 'pirinc pilavi': 'Rice', 'baldo': 'Rice', 'osmancik': 'Rice', 'bulgur': 'Bulgur',
  'makarna': 'Pasta', 'spagetti': 'Pasta', 'penne': 'Penne', 'sehriye': 'Vermicelli', 'mercimek': 'Lentils',
  'kirmizi mercimek': 'Lentils', 'yesil mercimek': 'GreenLentils', 'nohut': 'Chickpeas', 'kuru fasulye': 'WhiteBeans',
  'barbunya': 'KidneyBeans', 'taze fasulye': 'Beans', 'fasulye': 'Beans', 'bezelye': 'Peas', 'havuc': 'Carrot',
  'salatalik': 'Cucumber', 'hiyar': 'Cucumber', 'marul': 'Lettuce', 'kivircik': 'Lettuce', 'yaprakli sebze': 'Lettuce',
  'roka': 'Arugula', 'maydanoz': 'Herbs', 'dereotu': 'Dill', 'nane': 'Mint', 'taze yesillik': 'Herbs',
  'limon': 'Lemon', 'sarimsak': 'Garlic', 'sarmisak': 'Garlic', 'mantar': 'Mushroom', 'kabak': 'Zucchini',
  'balkabagi': 'Pumpkin', 'lahana': 'Cabbage', 'pazi': 'Chard', 'ispanak': 'Spinach', 'kereviz sapi': 'Celery',
  'elma': 'Apple', 'muz': 'Banana', 'portakal': 'Orange', 'cilek': 'Berry', 'seftali': 'Peach', 'armut': 'Pear',
  'uzum': 'Grape', 'karpuz': 'Watermelon', 'kavun': 'Melon', 'avokado': 'Avocado', 'ceviz': 'Nut', 'ceviz ici': 'Nut',
  'badem': 'Almond', 'findik': 'Hazelnut', 'bal': 'Honey', 'seker': 'Sugar', 'toz seker': 'Sugar', 'kakao': 'Cocoa',
  'cikolata': 'Chocolate', 'salca': 'Paste', 'salcasi': 'Paste', 'mayonez': 'Mayo', 'sirke': 'Vinegar', 'tuz': 'Salt',
  'karabiber': 'Black', 'pul biber': 'PepperFlakes', 'maya': 'Yeast', 'irmik': 'Semolina', 'yulaf': 'Oat',
  'kabartma tozu': 'Baking', 'nisasta': 'Starch', 'tahin': 'Tahini', 'pekmez': 'Molasses', 'tarhana': 'Tarhana',
  'yufka': 'Filo', 'misir': 'Corn', 'kapari': '', 'maden suyu': '', 'meyve suyu': '', 'cikolatali sut': '',
  'sutlu cikolata': 'Chocolate', 'patates cipsi': '', 'domates corbasi': '', 'balik kraker': '', 'findik kremasi': '',
  'bebek bezi': '', 'misir gevregi': '', 'domates sosu': 'Puree', 'yumurtali tart': '', 'tavuk bulyon': 'Bouillon',
};

String sade(String s) => foldTr(s).replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();

/// Yazıda geçen dolap malzemeleri. [etiketler]: malzeme -> Türkçe adı.
class MalzemeBulucu {
  final Map<String, String> etiketler;
  late final List<(String, String)> _sozluk;

  MalzemeBulucu(this.etiketler) {
    final s = <String, String>{
      for (final e in etiketler.entries)
        // "Su" her şeyin içinde geçer, dolapta da yeri yok.
        if (e.key != 'Water') sade(e.value): e.key,
      for (final e in _takma.entries)
        if (e.value.isEmpty || etiketler.containsKey(e.value)) e.key: e.value,
    };
    // Uzun ad önce: "ton balığı", "balık"tan; "çikolatalı süt", "süt"ten önce gelir.
    _sozluk = [for (final e in s.entries) (e.key, e.value)]
      ..sort((a, b) => b.$1.length.compareTo(a.$1.length));
  }

  /// Bir ürün adına en uygun malzeme; yoksa null.
  String? bul(String urun) => _bul(urun, 1).firstOrNull;

  /// Uzun yazıdaki (paket yazıları) bütün malzemeler.
  List<String> hepsi(String yazi) =>
      {for (final satir in yazi.split('\n')) ..._bul(satir, 9)}.toList();

  List<String> _bul(String yazi, int enCok) {
    // "SUT1L" ve "15LI" gibi bitişik yazılar ayrılır.
    var m = ' ${sade(yazi).replaceAllMapped(RegExp(r'([a-z])(\d)|(\d)([a-z])'), (x) => '${x[1] ?? x[3]} ${x[2] ?? x[4]}')} ';
    final out = <String>[];
    for (final (ad, id) in _sozluk) {
      if (!m.contains(' $ad ')) continue;
      m = m.replaceAll(' $ad ', ' | ');
      if (id.isEmpty) {
        if (enCok == 1) return const [];
        continue;
      }
      out.add(id);
      if (out.length == enCok) break;
    }
    return out;
  }
}
