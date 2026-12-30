import 'dart:typed_data';

/// Medya bölümündeki bir paylaşım. Telefonda durur; başkasına ancak
/// "Gönder" ile, seçilen uygulama üzerinden gider.
class Post {
  static const maxPhotos = 4;
  static const maxText = 500;

  final DateTime at;
  final String text;
  final List<String> files; // uygulama klasöründeki fotoğraf dosyaları
  final List<Uint8List> bytes; // dosya sistemi yoksa fotoğrafların kendisi

  /// Uygulamanın içindeki hazır fotoğraflar; yalnızca örnek paylaşımlarda.
  final List<String> assets;

  /// Paylaşım anında karta eklenen bilgiler: (ad, değer).
  final List<(String, String)> stats;

  /// Öncesi ve sonrası karşılaştırmasında iki fotoğrafın tarihi, yoksa boş.
  final List<String> dates;

  /// Paylaşımın geldiği bölüm: 'yemek', 'antrenman' ya da boş.
  final String tag;

  /// Hazır fotoğrafın atıfı (ör. tarif fotoğrafı); kartta görünmek zorunda.
  final String credit;

  /// Paylaşıma iliştirilen hareketin kimliği ya da boş.
  final String exercise;

  /// Alıntılanan paylaşımın zamanı; paylaşımlar zamanlarıyla tanınır.
  final DateTime? quoted;
  final List<PostReply> replies;
  final bool liked;

  /// Profilin en üstünde durur; hesapta en çok bir tane.
  final bool pinned;
  const Post(
      {required this.at,
      this.text = '',
      this.files = const [],
      this.bytes = const [],
      this.assets = const [],
      this.stats = const [],
      this.dates = const [],
      this.tag = '',
      this.credit = '',
      this.exercise = '',
      this.quoted,
      this.replies = const [],
      this.liked = false,
      this.pinned = false});

  int get photoCount => files.length + bytes.length + assets.length;
  bool get hasPhoto => photoCount > 0;
  bool get isComparison => dates.length == 2 && photoCount == 2;

  /// Yazıdaki #etiketler, aramada kullanılan sade haliyle.
  Set<String> get hashtags => {for (final m in hashtag.allMatches(text)) foldTr(m[0]!)};
  static final hashtag = RegExp(r'#[\p{L}\p{N}_]+', unicode: true);

  Post copyWith(
          {String? text,
          List<(String, String)>? stats,
          List<PostReply>? replies,
          bool? liked,
          bool? pinned}) =>
      Post(
          at: at,
          text: text ?? this.text,
          files: files,
          bytes: bytes,
          stats: stats ?? this.stats,
          dates: dates,
          tag: tag,
          credit: credit,
          exercise: exercise,
          quoted: quoted,
          replies: replies ?? this.replies,
          liked: liked ?? this.liked,
          pinned: pinned ?? this.pinned);

  Map<String, dynamic> toJson() => {
        't': at.millisecondsSinceEpoch,
        'x': text,
        if (files.isNotEmpty) 'f': files,
        if (dates.isNotEmpty) 'd': dates,
        if (tag.isNotEmpty) 'g': tag,
        if (credit.isNotEmpty) 'c': credit,
        if (exercise.isNotEmpty) 'h': exercise,
        if (quoted != null) 'q': quoted!.millisecondsSinceEpoch,
        if (replies.isNotEmpty) 'y': [for (final r in replies) r.toJson()],
        if (liked) 'b': true,
        if (pinned) 'p': true,
        's': [
          for (final (k, v) in stats) [k, v]
        ],
      };
  factory Post.fromJson(Map<String, dynamic> j) => Post(
        at: DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
        text: j['x'] as String,
        // Eski kayıtlarda tek dosya adı var.
        files: switch (j['f']) {
          final String one => [one],
          final List<dynamic> many => many.cast<String>(),
          _ => const [],
        },
        dates: (j['d'] as List?)?.cast<String>() ?? const [],
        tag: j['g'] as String? ?? '',
        credit: j['c'] as String? ?? '',
        exercise: j['h'] as String? ?? '',
        quoted: j['q'] == null ? null : DateTime.fromMillisecondsSinceEpoch(j['q'] as int),
        replies: [
          for (final r in j['y'] as List? ?? const []) PostReply.fromJson(r as Map<String, dynamic>)
        ],
        liked: j['b'] == true,
        pinned: j['p'] == true,
        stats: [
          for (final s in j['s'] as List) ((s as List)[0] as String, s[1] as String),
        ],
      );
}

/// Paylaşımın altına yazılan yanıt.
class PostReply {
  final DateTime at;
  final String text;
  const PostReply(this.at, this.text);
  Map<String, dynamic> toJson() => {'t': at.millisecondsSinceEpoch, 'x': text};
  factory PostReply.fromJson(Map<String, dynamic> j) =>
      PostReply(DateTime.fromMillisecondsSinceEpoch(j['t'] as int), j['x'] as String);
}

/// ISO kodundan bayrak.
String flagOf(String code) =>
    String.fromCharCodes(code.codeUnits.map((c) => 0x1F1E6 + c - 0x41));

/// Aramada büyük/küçük harf ve Türkçe karakter farkını yok sayar.
String foldTr(String s) {
  const from = 'İIıŞşĞğÜüÖöÇçâÂîÎ', to = 'iiissgguuooccaaii';
  return s
      .split('')
      .map((c) => from.contains(c) ? to[from.indexOf(c)] : c)
      .join()
      .toLowerCase()
      .trim();
}

/// Ülkeler; Türkiye başta, gerisi alfabe sırasında.
const countries = <String, String>{
  'TR': 'Türkiye',
  'AF': 'Afganistan',
  'DE': 'Almanya',
  'US': 'Amerika Birleşik Devletleri',
  'AD': 'Andorra',
  'AO': 'Angola',
  'AG': 'Antigua ve Barbuda',
  'AR': 'Arjantin',
  'AL': 'Arnavutluk',
  'AU': 'Avustralya',
  'AT': 'Avusturya',
  'AZ': 'Azerbaycan',
  'BS': 'Bahamalar',
  'BH': 'Bahreyn',
  'BD': 'Bangladeş',
  'BB': 'Barbados',
  'BY': 'Belarus',
  'BE': 'Belçika',
  'BZ': 'Belize',
  'BJ': 'Benin',
  'AE': 'Birleşik Arap Emirlikleri',
  'GB': 'Birleşik Krallık',
  'BO': 'Bolivya',
  'BA': 'Bosna-Hersek',
  'BW': 'Botsvana',
  'BR': 'Brezilya',
  'BN': 'Brunei',
  'BG': 'Bulgaristan',
  'BF': 'Burkina Faso',
  'BI': 'Burundi',
  'BT': 'Butan',
  'CV': 'Cabo Verde',
  'DZ': 'Cezayir',
  'DJ': 'Cibuti',
  'TD': 'Çad',
  'CZ': 'Çekya',
  'CN': 'Çin',
  'DK': 'Danimarka',
  'CD': 'Demokratik Kongo Cumhuriyeti',
  'TL': 'Doğu Timor',
  'DO': 'Dominik Cumhuriyeti',
  'DM': 'Dominika',
  'EC': 'Ekvador',
  'GQ': 'Ekvator Ginesi',
  'SV': 'El Salvador',
  'ID': 'Endonezya',
  'ER': 'Eritre',
  'AM': 'Ermenistan',
  'EE': 'Estonya',
  'SZ': 'Esvatini',
  'ET': 'Etiyopya',
  'MA': 'Fas',
  'FJ': 'Fiji',
  'CI': 'Fildişi Sahili',
  'PH': 'Filipinler',
  'PS': 'Filistin',
  'FI': 'Finlandiya',
  'FR': 'Fransa',
  'GA': 'Gabon',
  'GM': 'Gambiya',
  'GH': 'Gana',
  'GN': 'Gine',
  'GW': 'Gine-Bissau',
  'GD': 'Grenada',
  'GT': 'Guatemala',
  'GY': 'Guyana',
  'ZA': 'Güney Afrika',
  'KR': 'Güney Kore',
  'SS': 'Güney Sudan',
  'GE': 'Gürcistan',
  'HT': 'Haiti',
  'HR': 'Hırvatistan',
  'IN': 'Hindistan',
  'NL': 'Hollanda',
  'HN': 'Honduras',
  'IQ': 'Irak',
  'IR': 'İran',
  'IE': 'İrlanda',
  'ES': 'İspanya',
  'IL': 'İsrail',
  'SE': 'İsveç',
  'CH': 'İsviçre',
  'IT': 'İtalya',
  'IS': 'İzlanda',
  'JM': 'Jamaika',
  'JP': 'Japonya',
  'KH': 'Kamboçya',
  'CM': 'Kamerun',
  'CA': 'Kanada',
  'ME': 'Karadağ',
  'QA': 'Katar',
  'KZ': 'Kazakistan',
  'KE': 'Kenya',
  'CY': 'Kıbrıs',
  'KG': 'Kırgızistan',
  'KI': 'Kiribati',
  'CO': 'Kolombiya',
  'KM': 'Komorlar',
  'CG': 'Kongo Cumhuriyeti',
  'XK': 'Kosova',
  'CR': 'Kosta Rika',
  'KW': 'Kuveyt',
  'KP': 'Kuzey Kore',
  'MK': 'Kuzey Makedonya',
  'CU': 'Küba',
  'LA': 'Laos',
  'LS': 'Lesotho',
  'LV': 'Letonya',
  'LR': 'Liberya',
  'LY': 'Libya',
  'LI': 'Lihtenştayn',
  'LT': 'Litvanya',
  'LB': 'Lübnan',
  'LU': 'Lüksemburg',
  'HU': 'Macaristan',
  'MG': 'Madagaskar',
  'MW': 'Malavi',
  'MV': 'Maldivler',
  'MY': 'Malezya',
  'ML': 'Mali',
  'MT': 'Malta',
  'MH': 'Marshall Adaları',
  'MU': 'Mauritius',
  'MX': 'Meksika',
  'EG': 'Mısır',
  'FM': 'Mikronezya',
  'MN': 'Moğolistan',
  'MD': 'Moldova',
  'MC': 'Monako',
  'MR': 'Moritanya',
  'MZ': 'Mozambik',
  'MM': 'Myanmar',
  'NA': 'Namibya',
  'NR': 'Nauru',
  'NP': 'Nepal',
  'NE': 'Nijer',
  'NG': 'Nijerya',
  'NI': 'Nikaragua',
  'NO': 'Norveç',
  'CF': 'Orta Afrika Cumhuriyeti',
  'UZ': 'Özbekistan',
  'PK': 'Pakistan',
  'PW': 'Palau',
  'PA': 'Panama',
  'PG': 'Papua Yeni Gine',
  'PY': 'Paraguay',
  'PE': 'Peru',
  'PL': 'Polonya',
  'PT': 'Portekiz',
  'RO': 'Romanya',
  'RW': 'Ruanda',
  'RU': 'Rusya',
  'KN': 'Saint Kitts ve Nevis',
  'LC': 'Saint Lucia',
  'VC': 'Saint Vincent ve Grenadinler',
  'WS': 'Samoa',
  'SM': 'San Marino',
  'ST': 'Sao Tome ve Principe',
  'SN': 'Senegal',
  'SC': 'Seyşeller',
  'RS': 'Sırbistan',
  'SL': 'Sierra Leone',
  'SG': 'Singapur',
  'SK': 'Slovakya',
  'SI': 'Slovenya',
  'SB': 'Solomon Adaları',
  'SO': 'Somali',
  'LK': 'Sri Lanka',
  'SD': 'Sudan',
  'SR': 'Surinam',
  'SY': 'Suriye',
  'SA': 'Suudi Arabistan',
  'CL': 'Şili',
  'TJ': 'Tacikistan',
  'TZ': 'Tanzanya',
  'TH': 'Tayland',
  'TW': 'Tayvan',
  'TG': 'Togo',
  'TO': 'Tonga',
  'TT': 'Trinidad ve Tobago',
  'TN': 'Tunus',
  'TV': 'Tuvalu',
  'TM': 'Türkmenistan',
  'UG': 'Uganda',
  'UA': 'Ukrayna',
  'OM': 'Umman',
  'UY': 'Uruguay',
  'JO': 'Ürdün',
  'VU': 'Vanuatu',
  'VA': 'Vatikan',
  'VE': 'Venezuela',
  'VN': 'Vietnam',
  'YE': 'Yemen',
  'NZ': 'Yeni Zelanda',
  'GR': 'Yunanistan',
  'ZM': 'Zambiya',
  'ZW': 'Zimbabve',
};
