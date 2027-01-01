<p align="center"><img src="mentality_fit/assets/logo_acik.png" alt="MENTALITY FIT logosu" width="180"></p>

# MENTALITY FIT

Antrenman, yemek, su ve kilo takibini tek yerde toplayan Android uygulaması. Flutter ile yazıldı. Kayıtlar telefonda durur.

**[Son APK'yı indir](https://github.com/muhammedokbi/uygulamasinavi/releases/latest)**

<p>
<img src="docs/ekran/antrenman.webp" alt="Antrenman ekranı" width="200">
<img src="docs/ekran/medya.webp" alt="Medya akışı" width="200">
<img src="docs/ekran/kamera.webp" alt="Kamera bölümü" width="200">
<img src="docs/ekran/hareket.webp" alt="Hareketi gösteren 3D karakter" width="200">
<img src="docs/ekran/dukkan.webp" alt="Ejderha dükkanı" width="200">
<img src="docs/ekran/sen.webp" alt="Sen ekranı" width="200">
<img src="docs/ekran/tarifler.webp" alt="Tarifler ekranı" width="200">
<img src="docs/ekran/koc.webp" alt="MF Koç sohbeti" width="200">
<img src="docs/ekran/oyun.webp" alt="My Fit Arena savaşı" width="200">
</p>

## Bölümler

| Bölüm | Ne yapar |
|---|---|
| **Antrenman** | Ev ve salon için 820 hareket. 3D karakter her hareketi yapar, döndürülür, çalışan kasları renklenir ve sık hataları gösterir. "Odanda göster" karakteri telefonun AR desteğiyle odanın zeminine koyar. Set kaydı, günlük seri, su, yemek ve kilo özeti. Hareketler adıyla ya da tarif edilerek aranır. Haftalık set listesi kayıtlara göre kendini günceller. İstenirse her gün seçilen saatte "Hadi antrenmana" bildirimi. "Birlikte" seçilirse kamera her harekette vücudu izler, tekrarı ya da süreyi sayar. |
| **Yemek** | Tarif Kutusu: 48 tarif, evdeki malzemeye göre arama, adım adım pişirme. Yenen porsiyon günlük kalori ve protein hedefine işlenir. |
| **AI Koç** | Adı, boyu, kiloyu, favori yemekleri, serileri ve paylaşımları bilerek cevap veren sohbet. Anlatılan hareketi bulur, ağrı söylenince o gün yapılmayacakları ve yerine yapılacakları düğmeleriyle verir. |
| **Medya ve Liste** | Spor akışı: fotoğraf, yazı, hareket ve skor tabelası gibi büyük sayılarla paylaşım. Yanıt, alıntı, beğeni, #etiket araması, profil sayfası, öncesi ve sonrası karşılaştırması. Akışta günün hareketi ve son 7 günün özeti de çıkar. Sıralama aynı bölümde. Paylaşımlar telefonda durur, her birinden önce onay sorulur. |
| **Sen** | Boy, kilo ve hedefe göre günün önerisi, profil fotoğrafı, karanlık tema, 10 ana ekran widget'ı. |
| **Oyun** | My Fit Arena: üç yetenekle oynanan ejderha savaşı. Ejderha set, su, yemek ve antrenman günleriyle kalıcı olarak gelişir, seviye atladıkça büyür. Savaşta kazanılan altınla dükkandan miğfer, zırh, renk ve iksir alınır. Rakip bazen zayıf, bazen çok güçlü gelir. Rakibi bilgisayar oynar, internet gerekmez. |
| **Spor seti** | Tasarım aşamasındaki aletin tanıtımı: tartı, ekran ve harekete göre inip çıkan telefon yuvası. Henüz satılmıyor. |
| **Kamera** | Karışık tabaktaki yiyecekleri ayrı ayrı bulup kalori ve protein hesaplar. Buzdolabı fotoğrafından malzemeleri çıkarır, Yemek bölümündeki dolaba koyar ve yapılabilecek tarifleri gösterir. Barkoddan ürün değerlerini getirir, QR kod okur. Market fişini okuyup ürünleri dolaba, tutarı aylık toplama yazar. |

## Kurulum

1. [Releases](https://github.com/muhammedokbi/uygulamasinavi/releases/latest) sayfasından `.apk` dosyasını indir.
2. Dosyayı aç. Android sorarsa bu kaynaktan yüklemeye izin ver.

Android 7 ve üstü, 64 bit (arm64) telefon gerekir.

## Yapay zeka

MF Koç, TÜBİTAK BİLGEM'in Bilge 9B modelinden geliştirilen [OpenZeka-Bilge-9B](https://huggingface.co/bartowski/OPENZEKA_OpenZeka-Bilge-9B-V1.0-GGUF) ile **telefonun içinde** çalışır. Sohbet hiçbir sunucuya gitmez.

- Model APK'nın içinde değildir. AI Koç bölümündeki "İndir" düğmesiyle bir kez, Wi-Fi üzerinden iner (yaklaşık 4,2 GB).
- En az 8 GB bellekli telefon ister. Model yokken koç, kayıtlardan hazır cevap verir ve bunu ekranda belirtir.
- Yapay zekanın cevapları yanlış olabilir, tıbbi tavsiye yerine geçmez.

[Bilge ile geliştirilmiştir (Built with Bilge)](https://bilge.gov.tr/license). MENTALITY FIT, TÜBİTAK'ın ürünü değildir.

## Gizlilik

Hesap, kayıtlar, fotoğraflar ve sohbet telefonda saklanır. Kamera bölümünün fotoğrafları telefonda işlenir. İnternet, modelleri indirmek ve barkod aramak içindir; barkod aranırken Open Food Facts'e yalnızca barkodun sayısı gönderilir. Bir paylaşım ancak "Gönder" denip onaylanınca telefondan çıkar.

## Geliştirme

Flutter 3.50 ve Android SDK gerekir.

```bash
cd mentality_fit
flutter pub get
flutter analyze
flutter test
flutter build apk --release --split-per-abi --target-platform android-arm64
```

| Klasör | İçerik |
|---|---|
| `mentality_fit/lib/screens` | Ekranlar |
| `mentality_fit/lib/data` | Kayıtlar, hareketler, tekrar sayacı |
| `mentality_fit/lib/kamera` | Tabak, buzdolabı, barkod ve fiş okuma |
| `mentality_fit/lib/spor_seti` | Spor seti sayfası |
| `model` | Kamera bölümünün indirilen modeli ve model lisansları |
| `mentality_fit/lib/koc` | Yapay zeka koçu |
| `mentality_fit/lib/tarif_kutusu` | Yemek bölümü |
| `mentality_fit/hareket` | 3D karakter, hareketleri ve üretim betikleri |
| `mentality_fit/lib/oyun` | Oyunun ekranları ve telefondaki rakip |
| `mentality_fit/oyun/arena_core` | Oyunun kuralları |
| `mentality_fit/oyun/server` | Çevrimiçi maçlar için sunucu; uygulama henüz kullanmıyor |
| `mentality_fit/lib/kopru` | Yemek ve oyun ile spor arasındaki bağlantı |
| `site` | Tanıtım sitesi |

## Kaynaklar

- [hareket-rehberi](https://github.com/soups-sudo/hareket-rehberi): hareketleri yapan 3D karakter ve animasyonlarının çoğu. Ayrıntı [`mentality_fit/hareket`](mentality_fit/hareket) klasöründe.
- [Tarif Kutusu](https://github.com/Alp-a-max/tarif_kutusu_flutter): Yemek bölümü. Fotoğraf, tarif ve yazı tipi atıfları [`lib/tarif_kutusu/licenses`](mentality_fit/lib/tarif_kutusu/licenses) klasöründe.
- [VitaFit](https://github.com/Adaptorium/VitaFit): Kamera bölümünün fikri, besin değerleri ve modelleri. Model lisansları [`model`](model) klasöründe.
- [Unsplash](https://unsplash.com/license): Kamera ve Medya'daki örnek yemek fotoğrafları.
- [Open Food Facts](https://world.openfoodfacts.org): barkodlu ürün bilgileri (ODbL).
- [ML Kit](https://developers.google.com/ml-kit) ve [ONNX Runtime](https://onnxruntime.ai): yazı ve barkod okuma, modelleri çalıştırma.
- [free-exercise-db](https://github.com/yuhonas/free-exercise-db): hareket listesi.
- [MediaPipe](https://ai.google.dev/edge/mediapipe/solutions/vision/pose_landmarker): kamerayla vücut takibi.
- [llamadart](https://pub.dev/packages/llamadart): modeli telefonda çalıştırma.

## Lisans ve izin

Telif hakkı (c) 2027 Muhammed Okbi. Bu proje [Muhammed Okbi Lisansı 1.0](LICENSE) ile paylaşılır.

- **Kişisel kullanım:** ticari olmayan, kendi başına kullanım serbesttir.
- **Okul, üniversite, araştırma ve kurumlar:** ya Muhammed Okbi adı görünür biçimde yazılır ya da önceden yazılı izin alınır.
- **Paylaşma:** değiştirilmiş olsa bile her kopyada lisans ve şu satır kalır:
  `Copyright (c) 2027 Muhammed Okbi (https://github.com/Muhammedokbi)`
- **Ticari kullanım:** para kazanmak için veya şirkette kullanmadan önce yazılı izin şarttır.
- **İzin için iletişim:** [https://muhammedokbi.github.io/profile/](https://muhammedokbi.github.io/profile/)
- Başkalarına ait kütüphane, model, görsel ve yazı tipleri bu lisansa girmez, kendi lisanslarında kalır. Başkasına ait olanlar: `mentality_fit/lib/tarif_kutusu` (Tarif Kutusu, Alp-a-max), `mentality_fit/hareket` içindeki hareket-rehberi karakteri ve animasyonları, VitaFit'ten alınan parçalar, `model` klasöründeki modeller ve "Kaynaklar" bölümünde sayılan diğerleri.

**English:** Personal noncommercial use is free. Schools, universities, researchers and institutions must either visibly credit Muhammed Okbi or get prior written permission. Shared copies must keep the license and the copyright line above. Commercial use needs prior written permission: [contact](https://muhammedokbi.github.io/profile/). Third-party parts keep their own licenses.
