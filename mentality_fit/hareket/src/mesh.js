/* Unpacks data/body-*.json. The file holds the left half of the figure, deflated;
   this rebuilds both halves as plain vertex and index arrays. No libraries. */
(function (root) {
  'use strict';

  /** Raw deflate (RFC 1951). "size" is the length of the result, which the body file tells us. */
  function inflate(src, size) {
    const out = new Uint8Array(size); let ip = 0, op = 0, bit = 0, cnt = 0;
    const bits = n => { while (cnt < n) { bit |= src[ip++] << cnt; cnt += 8; } const v = bit & ((1 << n) - 1); bit >>>= n; cnt -= n; return v; };
    const table = lens => {
      const count = new Uint16Array(16), offs = new Uint16Array(16), symbols = new Uint16Array(lens.length);
      for (const l of lens) count[l]++; count[0] = 0;
      for (let i = 1; i < 16; i++) offs[i] = offs[i - 1] + count[i - 1];
      lens.forEach((l, i) => { if (l) symbols[offs[l]++] = i; });
      return { count, symbols };
    };
    const decode = t => { let code = 0, first = 0, index = 0; for (let l = 1; l < 16; l++) { code |= bits(1); const c = t.count[l]; if (code - c < first) return t.symbols[index + code - first]; index += c; first = first + c << 1; code <<= 1; } throw new Error('bad mesh data'); };
    const LB = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258], LX = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];
    const DB = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577], DX = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13];
    let last = 0;
    while (!last) {
      last = bits(1); const type = bits(2);
      if (type === 0) { bit = cnt = 0; const n = src[ip] | src[ip + 1] << 8; ip += 4; out.set(src.subarray(ip, ip + n), op); ip += n; op += n; continue; }
      let lit, dist;
      if (type === 1) { lit = table(Array.from({ length: 288 }, (_, i) => (i < 144 ? 8 : i < 256 ? 9 : i < 280 ? 7 : 8))); dist = table(new Array(30).fill(5)); }
      else {
        const nl = bits(5) + 257, nd = bits(5) + 1, nc = bits(4) + 4, cl = new Array(19).fill(0), order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15];
        for (let i = 0; i < nc; i++) cl[order[i]] = bits(3);
        const ct = table(cl), lens = [];
        while (lens.length < nl + nd) {
          const s = decode(ct); if (s < 16) { lens.push(s); continue; }
          const v = s === 16 ? lens[lens.length - 1] : 0; let r = s === 16 ? 3 + bits(2) : s === 17 ? 3 + bits(3) : 11 + bits(7); while (r--) lens.push(v);
        }
        lit = table(lens.slice(0, nl)); dist = table(lens.slice(nl));
      }
      for (;;) {
        const s = decode(lit); if (s < 256) { out[op++] = s; continue; } if (s === 256) break;
        let n = LB[s - 257] + bits(LX[s - 257]); const ds = decode(dist), d = DB[ds] + bits(DX[ds]);
        while (n--) { out[op] = out[op - d]; op++; }
      }
    }
    return out;
  }

  /** Returns { parts: [{ vert: Uint8Array (28 bytes per vertex), index: Uint16Array, count }] }. */
  function unpack(body) {
    if (body.unpacked) return body.unpacked;
    const raw = atob(body.mesh), zip = new Uint8Array(raw.length); for (let i = 0; i < raw.length; i++) zip[i] = raw.charCodeAt(i);
    const total = body.parts.reduce((s, p) => s + p[0] * 28 + (p[1] + p[2]) * 2, 0), d = inflate(zip, total); let o = 0;
    const words = n => { const a = new Uint16Array(n); let last = 0; for (let i = 0; i < n; i++) { const s = d[o + i] | d[o + n + i] << 8; last = last + (s >>> 1 ^ -(s & 1)) & 65535; a[i] = last; } o += n * 2; return a; };
    const parts = body.parts.map(([n, nt, ns]) => {
      const vert = new Uint8Array(n * 2 * 28), half = n * 28;
      for (let c = 0; c < 28; c++) {
        if (c < 6) { const w = words(n); for (let i = 0; i < n; i++) { const e = i * 28 + c, v = w[i], m = c === 0 ? 65535 - v : v; vert[e] = v & 255; vert[e + 1] = v >> 8; vert[half + e] = m & 255; vert[half + e + 1] = m >> 8; } c++; continue; }
        let last = 0;
        for (let i = 0; i < n; i++) {
          last = last + d[o + i] & 255; const e = i * 28 + c; let m = last;
          if (c === 8) m = -last & 255; else if (c >= 12 && c < 16 && last > 4) m = last < 17 ? last + 12 : last - 12;
          vert[e] = last; vert[half + e] = m;
        }
        o += n;
      }
      const t = words(nt), s = words(ns), index = new Uint16Array(nt * 2 + ns); index.set(t);
      for (let i = 0; i < nt; i += 3) { index[nt + i] = t[i] + n; index[nt + i + 1] = t[i + 2] + n; index[nt + i + 2] = t[i + 1] + n; }
      index.set(s, nt * 2);
      return { vert, index, count: n * 2 };
    });
    return (body.unpacked = { parts });
  }

  root.HR = root.HR || {};
  root.HR.mesh = { unpack, inflate };
})(typeof window !== 'undefined' ? window : this);
