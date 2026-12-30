// Karakterin her harekette eklem yerleri (santimetre): kamera takibinin karşılaştırma verisi.
// node noktalar.js && dart run hareket/takip.dart   (önce uret.py çalışır; Playwright gerekir)
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 64, height: 64 } });
  await p.goto('file://' + path.join(__dirname, '../assets/hareket/index.html'));
  const veri = await p.evaluate(() => {
    const cv = document.createElement('canvas'); document.body.append(cv);
    const v = new HR.Viewer(cv, { bodies: VERI.vucut, kind: 'm', bare: true }), V = HR.pose.vec; v.pause(); cancelAnimationFrame(v.raf);
    const id = {}; v.body.bones.forEach((b, i) => { id[b.name] = i; });
    // Sıra J ile aynı (lib/data/rep_counter.dart); eksenler MediaPipe gibi: y aşağı, z uzağa.
    const nokta = f => {
      const el = s => V.add(f.pos[id[s + '_hand']], V.qrot(f.q[id[s + '_hand']], V.mul(V.norm(V.sub(v.body.bones[id[s + '_farm0']].pos, v.body.bones[id[s + '_uarm0']].pos)), .1)));
      const l = [V.add(f.pos[id.head], V.qrot(f.q[id.head], [0, .06, .11]))];
      for (const k of ['uarm0', 'farm0', 'hand', 'thigh', 'shin', 'foot', '*', 'toe']) for (const s of ['L', 'R']) l.push(k === '*' ? el(s) : f.pos[id[s + '_' + k]]);
      return l.flatMap(a => [a[0], -a[1], -a[2]]).map(x => Math.round(x * 100));
    };
    const out = {};
    for (const ad in VERI.hareket) {
      v.setExercise(Object.assign({ id: ad }, VERI.hareket[ad]), true);
      const k = []; for (let c = 0; c < (v.clip.alternate ? 2 : 1); c++) for (let i = 0; i < 12; i++) k.push(nokta(v._solveAt(i / 12, c)));
      out[ad] = { s: v.clip.duration, k };
    }
    return out;
  });
  fs.writeFileSync(path.join(__dirname, '../test/veri/noktalar.json'), JSON.stringify(veri).replace(/\},"/g, '},\n"'));
  await b.close();
})();
