import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme.dart';

typedef GuideStep = (IconData, String, String);

/// Alt menüdeki bölümlerin öğreticileri; anahtar, bölümün menüdeki adıdır.
const guides = <String, List<GuideStep>>{
  'Medya ve Liste': [
    (Icons.home_rounded, 'Akış',
        'Paylaşımların, günün hareketi ve haftanın özeti burada akar. Üstten Antrenman ya da Yemek seç, yuvarlak fotoğrafından profiline gir.'),
    (Icons.add_rounded, 'Paylaş',
        'Alttaki artıyla fotoğraf ya da yazı ekle. Hareketini, setlerini ve serini skor tabelası gibi üstüne koy.'),
    (Icons.leaderboard_rounded, 'Sıralama',
        'Alttaki çubuğun solundaki simge listeyi açar. Listeye girmeden önce hangi bilgilerin görüneceği sorulur.'),
  ],
  'Kamera': [
    (Icons.photo_camera_rounded, 'Tabağını tara',
        'Karışık tabağı çek, içindekileri ayrı ayrı bulayım. Gramları düzelt, "Yedim, güne ekle" de.'),
    (Icons.kitchen_rounded, 'Buzdolabını çek',
        'Rafları çek, bulduklarım Yemek\'teki dolabına girsin. Onlarla yapabileceğin tarifler hemen çıkar.'),
    (Icons.qr_code_scanner_rounded, 'Barkod, QR ve fiş',
        'Paketin barkodundan değerlerini gör. Market fişini okut; aldıkların dolabına, tutarı aylık toplamına yazılsın.'),
  ],
  'Yemek': [
    (Icons.restaurant_rounded, 'Tarif bul',
        'Keşfet\'te öneriler, Tarifler\'de arama ve filtreler var. Mutfağım\'a evdeki malzemeleri koyunca yapabileceklerin çıkar.'),
    (Icons.play_arrow_rounded, 'Pişir ve güne ekle',
        'Tarifte "Pişirmeye başla" adım adım anlatır. "Yedim, güne ekle" kaloriyi ve proteini günlük hedefine işler.'),
    (Icons.share_rounded, 'Beğendiğini paylaş',
        'Beğendiğin yemeği tarif sayfasındaki "Beğendim, medyada paylaş" düğmesiyle Medya\'ya koy.'),
  ],
  'Sen': [
    (Icons.person_rounded, 'Senin sayfan',
        'Boyuna, kilona ve hedefine göre günün önerisi burada. Yuvarlağa dokunup fotoğrafını ekleyebilirsin.'),
    (Icons.monitor_weight_rounded, 'Kilonu takip et',
        'Aşağıdaki "Bugünkü kiloyu gir" ile değişimi izle.'),
    (Icons.dark_mode_rounded, 'Tema ve widget\'lar',
        'Üstteki ay simgesi karanlık temayı açar. Widget\'lar ve su hatırlatıcısı da bu sayfanın altında.'),
  ],
  'AI Koç': [
    (Icons.auto_awesome_rounded, 'Koçuna sor',
        'Ne yiyeceğini, ne çalışacağını sor. Bir hareketi anlat, koç bulup "Bence bunu yap" düğmesini versin. Ağrını söyle, yerine yapacağını söylesin.'),
    (Icons.event_note_rounded, 'Haftalık listen',
        'Üstteki takvim simgesinde haftanın set listesi var. Setlerini girdikçe kendini günceller.'),
    (Icons.download_rounded, 'Bilge\'yi indir',
        'Cevapları TÜBİTAK\'ın Bilge modeli telefonunun içinde yazar. Model bir kez iner, sonra internet gerekmez.'),
    (Icons.lock_rounded, 'Yazdıkların telefonda kalır',
        'Sohbet ve kayıtların hiçbir yere gönderilmez. Koçun neleri bildiğine üstteki kişi simgesinden bak.'),
  ],
  'Oyun': [
    (Icons.sports_esports_rounded, 'Ejderhanla savaş',
        '"Savaş bul"a dokun, üç yetenekle rakibi yen. Rakip bazen zayıf, bazen çok güçlü gelir; güçlüyü yenince daha çok altın kazanırsın.'),
    (Icons.fitness_center_rounded, 'Gücü spordan gelir',
        'Setler kuvveti, su ve yemek enerjiyi, antrenman günlerin dayanıklılığı kalıcı artırır. Seviye 5, 10 ve 20\'de ejderhan büyür.'),
    (Icons.storefront_rounded, 'Altınla eşya al',
        'Savaşlardan altın gelir. Oyunun en üstündeki Dükkan\'dan miğfer, zırh, renk ya da iksir al, ejderhana tak.'),
  ],
  'Antrenman': [
    (Icons.water_drop_rounded, 'Günün özeti',
        'Suyunu artı düğmesiyle ekle. Yediklerin ve kilon da aynı kartta görünür.'),
    (Icons.fitness_center_rounded, 'Hareketini seç',
        'Üstteki aramaya adını yaz ya da hareketi anlat. Tek başına yaparsan 3D karakter gösterir, istersen odana da gelir.'),
    (Icons.videocam_rounded, 'Birlikte yapalım',
        'Kamera bütün hareketlerde seni izler, doğru tekrarları ya da süreyi sayar. Her gün bir set girince serin uzar.'),
  ],
};

/// Bölüm ilk kez açıldığında öğreticisini gösterir.
Future<void> showGuideOnce(BuildContext context, String section) async {
  final store = StoreScope.of(context);
  if (store.seenGuides.contains(section)) return;
  await store.markGuideSeen(section);
  if (context.mounted) await showGuide(context, section);
}

Future<void> showGuide(BuildContext context, String section) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: MFColors.bg,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _Guide(section: section),
    );

class _Guide extends StatefulWidget {
  final String section;
  const _Guide({required this.section});
  @override
  State<_Guide> createState() => _GuideState();
}

class _GuideState extends State<_Guide> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final steps = guides[widget.section]!;
    final (icon, title, text) = steps[_i];
    final last = _i == steps.length - 1;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 48,
                child: Row(children: [
                  Expanded(
                    child: Text(
                        steps.length == 1
                            ? widget.section
                            : '${widget.section}, ${_i + 1} / ${steps.length}',
                        style: MFText.muted.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  if (!last)
                    TextButton(
                        onPressed: () => Navigator.pop(context), child: const Text('Geç')),
                ]),
              ),
              const SizedBox(height: 8),
              Container(
                width: 84,
                height: 84,
                decoration:
                    const BoxDecoration(color: MFColors.accent, shape: BoxShape.circle),
                child: Icon(icon, size: 42, color: MFColors.onAccent),
              ),
              const SizedBox(height: 20),
              Text(title, style: MFText.title),
              const SizedBox(height: 8),
              // Adımlar arasında düğme yerinden oynamasın.
              ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 88),
                  child: Text(text, style: MFText.body.copyWith(fontSize: 16))),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => last ? Navigator.pop(context) : setState(() => _i++),
                child: Text(last ? 'Anladım' : 'İleri'),
              ),
            ]),
      ),
    );
  }
}
