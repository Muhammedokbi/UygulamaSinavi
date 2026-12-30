# 3D hareket karakteri

Hareketleri yapan karakter [soups-sudo/hareket-rehberi](https://github.com/soups-sudo/hareket-rehberi) deposundandır.

- `data/` ve `src/mesh.js`, `src/pose.js`: o depodan, değiştirilmeden.
- `src/viewer.js`: o depodan. Kablo, düz bar, top, ayak platformu, sabit kutular ve saydam zemin eklendi.
- `src/sahne.js`: uygulamanın karaktere verdiği komutlar.
- `uret.py`: uygulamadaki her hareket kalıbını karakterin bir hareketine bağlar, o depoda olmayan kalıpları tanımlar, `assets/hareket/` altını yazar.
- `resim.js`: listelerdeki küçük hareketli resimleri çizer.

Bir hareketi değiştirdikten sonra: `python3 uret.py && node resim.js`
