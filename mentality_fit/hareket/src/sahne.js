/* Uygulamanın 3D karaktere verdiği komutlar (lib/hareket/canli_karakter.dart).
   Tarayıcıda denemek için: index.html#<hareket>,<m|f>,<zemin rengi> */
(function () {
  'use strict';
  const D = window.VERI, [ad, vucut, zemin] = decodeURIComponent(location.hash.slice(1)).split(',');
  const haber = m => { if (window.Hareket) window.Hareket.postMessage(m); };
  try {
    const v = new HR.Viewer(document.getElementById('c'), { bodies: D.vucut, kind: vucut || 'm', background: zemin || '#383838' });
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
    if (ad) MF.ac(ad, vucut || 'm', zemin || '#383838');
    haber('kuruldu');
  } catch (e) { haber('hata'); }
})();
