/* Uygulamanın 3D karaktere verdiği komutlar (lib/hareket/canli_karakter.dart).
   Tarayıcıda denemek için: index.html#<hareket>,<m|f>,<zemin rengi> */
(function () {
  'use strict';
  const D = window.VERI, [ad, vucut, zemin] = decodeURIComponent(location.hash.slice(1)).split(','), ar = ad === 'ar';
  const haber = m => { if (window.Hareket) window.Hareket.postMessage(m); };
  try {
    const v = new HR.Viewer(document.getElementById('c'), { bodies: D.vucut, kind: vucut || 'm', background: zemin || '#383838', bare: ar });
    let ex = null;
    window.MF = {
      v,
      ac: (id, kim, renk) => {
        v.setBody(kim); v.setBackground(renk); ex = Object.assign({ id }, D.hareket[id]); v.setExercise(ex, true); v.setAutoRotate(false);
        requestAnimationFrame(() => requestAnimationFrame(() => haber('hazir')));
      },
      hata: i => { const w = i === null ? null : ex.wrong[i]; v.setVariant(w ? HR.pose.spoil(ex.motion, w) : ex.motion); },
      oynat: on => (on ? v.play() : v.pause()),
      bak: yon => v.setView(yon), hiz: s => v.setSpeed(s)
    };
    if (ar) arKur();
    else if (ad) MF.ac(ad, vucut || 'm', zemin || '#383838');
    haber('kuruldu');
    /* AR: telefonun kamerası arkada durur, sahne saydamdır. Karakter yere konur,
       kamera nereye bakarsa oradan çizilir. Matrisler sütun sıralı, ölçü metredir. */
    function arKur() {
      const cv = v.canvas, parmak = new Map(); let don = 0, boy = 1, yol = 0, ara = 0;
      v.maxDpr = 1.5; cv.style.visibility = 'hidden';
      const carp = (a, b) => { const o = new Float32Array(16); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) for (let k = 0; k < 4; k++) o[c * 4 + r] += a[k * 4 + r] * b[c * 4 + k]; return o; };
      // V: dünya -> kamera, P: izdüşüm, yer: karakterin ayağı, yon: karakterden kameraya yatay açı (radyan).
      MF.ar = (V, P, x, y, z, yon) => {
        if (!ex) return;
        const a = yon - ex.motion.camera.yaw * Math.PI / 180 + don, c = Math.cos(a) * boy, s = Math.sin(a) * boy;
        const M = [c, 0, -s, 0, 0, boy, 0, 0, s, 0, c, 0, x, y, z, 1];
        const g = [0, 1, 2].map(i => -(V[i * 4] * V[12] + V[i * 4 + 1] * V[13] + V[i * 4 + 2] * V[14])), d = [g[0] - x, g[1] - y, g[2] - z], b2 = boy * boy;
        v.ar = { vp: carp(P, carp(V, M)), eye: [(c * d[0] - s * d[2]) / b2, d[1] / boy, (s * d[0] + c * d[2]) / b2] };
        v.dirty = true; cv.style.visibility = 'visible';
      };
      MF.gizle = () => { cv.style.visibility = 'hidden'; };
      // Sürükleyince döner, iki parmakla büyür küçülür, dokununca oraya taşınır.
      const tut = (ad, f) => window.addEventListener(ad, e => { e.stopPropagation(); f(e); }, true);
      document.documentElement.style.touchAction = 'none';
      tut('pointerdown', e => { if (!parmak.size) yol = 0; parmak.set(e.pointerId, [e.clientX, e.clientY]); ara = 0; });
      tut('pointermove', e => {
        const p = parmak.get(e.pointerId); if (!p) return;
        const dx = e.clientX - p[0]; yol += Math.abs(dx) + Math.abs(e.clientY - p[1]); parmak.set(e.pointerId, [e.clientX, e.clientY]);
        if (parmak.size === 1 && yol > 10) don += dx * 0.012;
        else if (parmak.size === 2) { const [m, n] = [...parmak.values()], u = Math.hypot(m[0] - n[0], m[1] - n[1]); if (ara) boy = Math.max(.25, Math.min(1.5, boy * u / ara)); ara = u; }
      });
      tut('pointerup', e => { const tek = parmak.size === 1; parmak.delete(e.pointerId); ara = 0; if (tek && yol <= 10) { don = 0; haber('dokun,' + e.clientX / innerWidth + ',' + e.clientY / innerHeight); } });
      tut('pointercancel', e => { parmak.delete(e.pointerId); ara = 0; });
    }
  } catch (e) { haber('hata'); }
})();
