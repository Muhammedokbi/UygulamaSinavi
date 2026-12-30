// Listelerdeki küçük hareketli resimler: her hareket için 12 karelik saydam bir şerit.
// node resim.js [hareket ...]   (ad verilmezse hepsi; önce uret.py çalışır; Playwright gerekir)
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const kok = path.join(__dirname, '../assets/hareket'), KARE = 12, BOY = 220, ISCI = 4;
(async () => {
  const yalniz = process.argv.slice(2);
  if (!yalniz.length) for (const f of fs.readdirSync(kok)) if (f.endsWith('.webp')) fs.unlinkSync(path.join(kok, f));
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  await Promise.all(Array.from({ length: ISCI }, async (_, w) => {
    const p = await b.newPage({ viewport: { width: 64, height: 64 } });
    await p.goto('file://' + kok + '/index.html');
    const adlar = (await p.evaluate(() => {
      window.cv = document.createElement('canvas'); document.body.append(cv);
      window.v = new HR.Viewer(cv, { bodies: VERI.vucut, kind: 'm', bare: true }); v.pause(); cancelAnimationFrame(v.raf);
      return Object.keys(VERI.hareket);
    })).filter(a => !yalniz.length || yalniz.includes(a));
    for (let i = w; i < adlar.length; i += ISCI) {
      const url = await p.evaluate(([id, n, s]) => {
        const o = document.createElement('canvas'); o.width = s * n; o.height = s; const g = o.getContext('2d');
        cv.width = cv.height = s; v.aspect = 1;
        v.setExercise(Object.assign({ id }, VERI.hareket[id]), true); v.goal.dist *= .93; v.cam.dist = v.goal.dist;
        for (let k = 0; k < n; k++) { v.phase = k / n; v.mix = null; v._pose(); v._render(true); g.drawImage(cv, k * s, 0); }
        return o.toDataURL('image/webp', .72);
      }, [adlar[i], KARE, BOY]);
      fs.writeFileSync(path.join(kok, adlar[i] + '.webp'), Buffer.from(url.split(',')[1], 'base64'));
    }
  }));
  await b.close();
})();
