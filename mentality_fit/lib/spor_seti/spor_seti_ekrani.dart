import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../screens/workout_tab.dart' show fmtKg;
import '../theme.dart';
import '../widgets/exercise_animation.dart';

/// Telefonun bir hareketi izlerken duracağı yer: 0 en alt, 1 en üst.
typedef TelefonYeri = ({String hareket, double yukseklik, String neden});

const telefonYerleri = <TelefonYeri>[
  (
    hareket: 'pushup',
    yukseklik: .05,
    neden: 'Telefon yere yakın iner, seni yandan görür. Belinin düz durduğu böyle anlaşılır.'
  ),
  (
    hareket: 'airsquat',
    yukseklik: .6,
    neden: 'Telefon bel hizasına çıkar, karşıdan bakar. İki dizin ve inişin birlikte görünür.'
  ),
  (
    hareket: 'curl',
    yukseklik: .85,
    neden: 'Telefon göğüs hizasına çıkar. Dirseklerin ve omuzların ortada kalır.'
  ),
  (
    hareket: 'crunch',
    yukseklik: .15,
    neden: 'Telefon diz altına iner, yandan bakar. Omuzlarının ne kadar kalktığı görünür.'
  ),
];

void sporSetiAc(BuildContext context) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => const SporSetiEkrani()));

/// Sen bölümündeki tanıtım kartı.
class SporSetiKarti extends StatelessWidget {
  const SporSetiKarti({super.key});
  @override
  Widget build(BuildContext context) => Material(
        color: MFDark.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => sporSetiAc(context),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _AletFotosu(oran: 1.7),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Spor seti',
                    style: TextStyle(
                        fontSize: 24,
                        height: 1.1,
                        letterSpacing: -.5,
                        fontWeight: FontWeight.w900,
                        color: MFDark.text)),
                SizedBox(height: 6),
                Text('Tartısı, ekranı ve kendi inip çıkan telefon yuvası olan alet. Tasarım '
                    'aşamasında, premium hesapla gelecek.',
                    style: TextStyle(fontSize: 14, height: 1.4, color: MFDark.textSoft)),
              ]),
            ),
          ]),
        ),
      );
}

/// Aletin üç boyutlu tasarımı.
class _AletFotosu extends StatelessWidget {
  final double oran;
  const _AletFotosu({required this.oran});
  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: oran,
        child: Image.asset('assets/spor_seti/alet.webp',
            fit: BoxFit.cover,
            semanticLabel: 'Spor setinin tasarımı: tepede ekran, çubukta telefon yuvası'),
      );
}

/// Tasarlanan spor setinin sayfası. Alet henüz satılmıyor; ödeme alınmaz.
class SporSetiEkrani extends StatelessWidget {
  const SporSetiEkrani({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return Scaffold(
      appBar: AppBar(
          backgroundColor: MFColors.bg,
          title: const Text('Spor seti', style: TextStyle(fontWeight: FontWeight.w800))),
      body: SafeArea(
        top: false,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(28), child: const _AletFotosu(oran: 4 / 3)),
          const SizedBox(height: 18),
          Text('Telefonu tak, tartıya çık, başla.', style: MFText.title),
          const SizedBox(height: 8),
          Text('Hareketi seç, telefonun nereye gideceğini gör.', style: MFText.body),
          const SizedBox(height: 16),
          const _Sahne(),
          const SizedBox(height: 30),
          Text('Aletin ekranında', style: MFText.heading),
          const SizedBox(height: 4),
          Text('Telefon takılınca uygulamadaki bilgilerin burada açılır. Bunlar bugünkü halin.',
              style: MFText.muted),
          const SizedBox(height: 14),
          _AletEkrani(store),
          const SizedBox(height: 30),
          _Satir(
              Icons.monitor_weight_rounded,
              'Kilon kendiliğinden yazılır',
              store.body == null
                  ? 'Tartıya çıkınca kilon uygulamaya geçer.'
                  : 'Tartıya çıkınca kilon uygulamaya geçer, elle girmen gerekmez. Son kaydın '
                      '${fmtKg(store.body!.weightKg)} kg.'),
          const _Satir(Icons.swap_vert_rounded, 'Telefon doğru açıya gelir',
              'Seçtiğin harekete göre yuva çubukta yukarı ya da aşağı kayar.'),
          const _Satir(Icons.workspace_premium_rounded, 'Premium hesap setle gelir',
              'Seti alan hesap premium olur. Bir kez ödenir, abonelik yoktur.'),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: MFColors.surface, borderRadius: BorderRadius.circular(24)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Henüz satışta değil', style: MFText.heading),
              const SizedBox(height: 6),
              Text('Set tasarım aşamasında. Satışa çıkınca buradan alınacak; fiyatı ve premium\'un '
                  'içindekiler o zaman burada yazacak.',
                  style: MFText.body),
              const SizedBox(height: 16),
              const FilledButton(onPressed: null, child: Text('Satın al')),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Satir extends StatelessWidget {
  final IconData icon;
  final String ad;
  final String alt;
  const _Satir(this.icon, this.ad, this.alt);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 28, color: MFColors.bright),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ad, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(alt, style: MFText.muted),
            ]),
          ),
        ]),
      );
}

/// Hareket seçilince telefonun çubukta kaydığı sahne.
class _Sahne extends StatefulWidget {
  const _Sahne();
  @override
  State<_Sahne> createState() => _SahneState();
}

class _SahneState extends State<_Sahne> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final y = telefonYerleri[_i];
    final sakin = MediaQuery.disableAnimationsOf(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        height: 300,
        clipBehavior: Clip.antiAlias,
        decoration:
            BoxDecoration(color: MFDark.surface, borderRadius: BorderRadius.circular(28)),
        child: ExcludeSemantics(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: y.yukseklik),
            duration: sakin ? Duration.zero : const Duration(milliseconds: 900),
            curve: Curves.easeInOutCubic,
            builder: (context, h, kisi) => CustomPaint(
                painter: AletCizimi(yukseklik: h, sol: .27), child: kisi),
            child: Row(children: [
              const Spacer(flex: 46),
              Expanded(
                flex: 54,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 40, 6, 24),
                  child: ExerciseAnimation(
                      key: ValueKey(y.hareket), exerciseId: y.hareket, playing: !sakin),
                ),
              ),
            ]),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final (i, t) in telefonYerleri.indexed)
          ChoiceChip(
            label: Text(exerciseById(t.hareket).name),
            selected: i == _i,
            showCheckmark: false,
            backgroundColor: MFColors.surface,
            selectedColor: MFColors.accent,
            side: BorderSide.none,
            shape: const StadiumBorder(),
            labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: i == _i ? MFColors.onAccent : MFColors.text),
            onSelected: (_) => setState(() => _i = i),
          ),
      ]),
      const SizedBox(height: 8),
      Text(y.neden, style: MFText.body),
    ]);
  }
}

/// Aletin yatay ekranının örneği; sayılar hesabın bugünkü sayılarıdır.
class _AletEkrani extends StatelessWidget {
  final AppStore store;
  const _AletEkrani(this.store);
  @override
  Widget build(BuildContext context) {
    final b = store.body;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: MFDark.tile, borderRadius: BorderRadius.circular(24)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(color: MFDark.bg, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(store.profile.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800, color: MFDark.text)),
            ),
            const SizedBox(width: 10),
            SizedBox(width: 30, height: 22, child: Image.asset('assets/logo.png')),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 20, runSpacing: 14, children: [
            _sayi(b == null ? '–' : fmtKg(b.weightKg), 'kg'),
            _sayi('${store.streak}', 'gün seri'),
            _sayi('${store.todaySets.length}', 'set'),
            _sayi('${store.waterToday}/${store.waterGoal}', 'bardak su'),
            _sayi('${store.kcalToday}', 'kcal'),
          ]),
        ]),
      ),
    );
  }

  Widget _sayi(String deger, String ad) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(deger,
            style: const TextStyle(
                fontSize: 26,
                height: 1.1,
                letterSpacing: -.6,
                fontWeight: FontWeight.w900,
                color: MFDark.text)),
        Text(ad, style: const TextStyle(fontSize: 13, color: MFDark.textSoft)),
      ]);
}

/// Aletin önden çizimi: tartı, çubuk, ekran ve çubukta kayan telefon.
class AletCizimi extends CustomPainter {
  final double yukseklik;

  /// Çubuğun yatay yeri, genişliğin oranı.
  final double sol;

  const AletCizimi({required this.yukseklik, required this.sol});

  @override
  void paint(Canvas canvas, Size s) {
    final x = s.width * sol, yer = s.height - 24;
    RRect kutu(Offset m, double w, double h, double r) => RRect.fromRectAndRadius(
        Rect.fromCenter(center: m, width: w, height: h), Radius.circular(r));
    Paint dolu(Color c) => Paint()..color = c;
    const govde = Color(0xFF4A4A4A), cerceve = Color(0xFF8C8C8C);

    final ekran = Offset(x, 48);
    final ust = ekran.dy + 62, alt = yer - 44;
    final tel = Offset(x, alt + (ust - alt) * yukseklik);

    final hedefUst = s.height * .2, hedefAlt = yer;
    canvas.drawPath(
        Path()
          ..moveTo(tel.dx + 8, tel.dy - 12)
          ..lineTo(s.width, hedefUst)
          ..lineTo(s.width, hedefAlt)
          ..lineTo(tel.dx + 8, tel.dy - 6)
          ..close(),
        Paint()
          ..shader = LinearGradient(colors: [
            MFColors.accent.withValues(alpha: .42),
            MFColors.accent.withValues(alpha: .04),
          ]).createShader(Rect.fromLTRB(tel.dx, 0, s.width, s.height)));
    // Çubuk ve içindeki ray
    canvas.drawRRect(
        RRect.fromLTRBR(x - 7, ekran.dy, x + 7, yer, Radius.circular(7)),
        dolu(govde));
    canvas.drawLine(Offset(x, ust - 20), Offset(x, yer - 16),
        dolu(MFColors.accent)..strokeWidth = 2.5);
    // Tartı
    canvas.drawRRect(kutu(Offset(x, yer + 3), 104, 13, 6), dolu(govde));
    canvas.drawRRect(kutu(Offset(x, yer + 8), 96, 3, 1.5), dolu(MFColors.accent));
    // Ekran
    canvas.drawRRect(kutu(ekran, 92, 60, 9), dolu(cerceve));
    canvas.drawRRect(kutu(ekran, 84, 52, 6), dolu(MFDark.bg));
    void cizgi(double dx, double dy, double w, double h, Color c) =>
        canvas.drawRRect(kutu(ekran + Offset(dx, dy), w, h, 2), dolu(c));
    cizgi(-16, -13, 36, 9, MFDark.text);
    cizgi(-22, 1, 24, 4, cerceve);
    for (final (i, h) in const [8.0, 14.0, 11.0, 20.0].indexed) {
      cizgi(12 + i * 7, 14 - h / 2, 4.5, h, MFColors.accent);
    }
    cizgi(-20, 12, 28, 4, cerceve);
    // Yuva ve telefon
    canvas.drawRRect(kutu(tel + Offset(0, 23), 40, 10, 4), dolu(MFColors.accent));
    canvas.drawRRect(kutu(tel, 32, 58, 6), dolu(cerceve));
    canvas.drawRRect(kutu(tel, 28, 54, 4.5), dolu(MFDark.bg));
    canvas.drawCircle(tel - Offset(0, 21), 2.6, dolu(MFColors.accent));
  }

  @override
  bool shouldRepaint(AletCizimi old) =>
      old.yukseklik != yukseklik || old.sol != sol;
}
