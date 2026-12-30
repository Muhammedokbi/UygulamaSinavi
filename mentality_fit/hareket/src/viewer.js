/* HR.Viewer: draws the 3D figure with plain WebGL2, no libraries.
   It knows nothing about menus, so it can be used on its own in another app. */
(function (root) {
  'use strict';
  const P = root.HR.pose, V = P.vec;
  const RAD = Math.PI / 180, FOV = 26 * RAD;

  const SKIN = `
uniform vec4 uDQ[58];
void dq(in vec4 ids, in vec4 w, out vec4 r, out vec4 d) {
  vec4 r0 = uDQ[int(ids.x) * 2]; r = r0 * w.x; d = uDQ[int(ids.x) * 2 + 1] * w.x;
  for (int k = 1; k < 4; k++) {
    int i = int(ids[k]) * 2; float s = dot(uDQ[i], r0) < 0. ? -w[k] : w[k];
    r += uDQ[i] * s; d += uDQ[i + 1] * s;
  }
  float l = length(r); r /= l; d /= l;
}
vec3 turn(vec4 q, vec3 v) { return v + 2. * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
vec3 place(vec4 r, vec4 d, vec3 v) { return turn(r, v) + 2. * (r.w * d.xyz - d.w * r.xyz + cross(r.xyz, d.xyz)); }
`;
  const VS_BODY = `#version 300 es
precision highp float;
layout(location=0) in vec3 aPos; layout(location=1) in vec2 aAO; layout(location=2) in vec3 aNor;
layout(location=3) in vec4 aBone; layout(location=4) in vec4 aBW; layout(location=5) in vec4 aMus; layout(location=6) in vec4 aMW; layout(location=7) in float aFib;
uniform mat4 uVP, uLight; uniform float uHeat[16];
out vec3 vPos, vNor, vRest; out vec4 vSh; out float vAO, vHeat, vCloth, vFib; flat out float vId;
${SKIN}
void main() {
  vec3 rest = vec3(aPos.x * 2. - 1., aPos.y * 2. - .1, aPos.z * 2. - 1.);
  vec4 r, d; dq(aBone, aBW, r, d);
  vHeat = 0.; for (int k = 0; k < 4; k++) vHeat += uHeat[int(aMus[k])] * aMW[k];
  // Muscles that work hard swell a little.
  vPos = place(r, d, rest + aNor * .0035 * smoothstep(.45, 1., vHeat)); vNor = turn(r, aNor); vRest = rest; vAO = aAO.x;
  vCloth = (aAO.y * 2. - 1.) * .03; vFib = aFib * .12;
  vId = aMW.x > .4 ? aMus.x + 1. : 0.;
  vSh = uLight * vec4(vPos + vNor * .006, 1.);
  gl_Position = uVP * vec4(vPos, 1.);
}`;
  const LIGHT = `
uniform vec3 uKey, uEye; uniform highp sampler2DShadow uShadow;
float shade(vec4 s) {
  vec3 c = s.xyz * .5 + .5; if (c.x < 0. || c.y < 0. || c.x > 1. || c.y > 1.) return 1.;
  float a = 0.; for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) a += texture(uShadow, vec3(c.xy + vec2(i, j) * .0011, c.z - .0012));
  return a / 9.;
}
vec3 lin(vec3 c) { return pow(c, vec3(2.2)); }
// soft: 1 = light wraps around the form like it does in skin; fuzz: the pale rim of woven cloth.
vec3 lit2(vec3 base, vec3 n, vec3 pos, float ao, float sh, float gloss, float glow, float soft, float fuzz) {
  vec3 v = normalize(uEye - pos), h = normalize(v + uKey);
  float nl = dot(n, uKey), k = max(nl, 0.) * sh, up = n.y * .5 + .5;
  float w = max((nl + .32) / 1.32, 0.); w = w * w * mix(.45, 1., sh);
  vec3 key = mix(vec3(k), vec3(mix(k, w, .55), mix(k, w, .30), mix(k, w, .22)), soft);
  vec3 amb = mix(vec3(.15, .23, .26), vec3(.56, .64, .67), up) * mix(.22, 1., ao);
  float side = max(dot(n, normalize(vec3(-uKey.x, .25, -uKey.z))), 0.);
  float fres = pow(1. - max(dot(n, v), 0.), 3.);
  vec3 c = base * (amb * .80 + vec3(1.24, 1.13, 1.0) * key * mix(.55, 1., ao) + vec3(.16, .26, .30) * side * ao);
  c += vec3(1., .97, .92) * pow(max(dot(n, h), 0.), mix(12., 70., gloss)) * mix(.035, .34, gloss) * k * ao;
  c += vec3(.42, .70, .76) * fres * mix(.20, .10, fuzz) * ao * (1. - glow) + base * fres * fuzz * .9 * ao;
  return pow(c, vec3(1. / 2.2));
}
vec3 lit(vec3 base, vec3 n, vec3 pos, float ao, float sh, float gloss, float glow) { return lit2(base, n, pos, ao, sh, gloss, glow, 0., 0.); }`;
  const FS_BODY = `#version 300 es
precision highp float;
in vec3 vPos, vNor, vRest; in vec4 vSh; in float vAO, vHeat, vCloth, vFib; flat in float vId; out vec4 o;
uniform bool uPick; uniform float uFem; uniform vec4 uSpot[6];
${LIGHT}
float edge(float a, float x) { float w = fwidth(x) * .8 + 1e-5; return smoothstep(a - w, a + w, x); }
void main() {
  if (uPick) { o = vec4(vId / 255., 0., 0., 1.); return; }
  vec3 n = normalize(vNor); float ax = abs(vRest.x), y = vRest.y, z = vRest.z;
  vec3 body = lin(vec3(.825, .745, .685)), ink = lin(vec3(.085, .165, .195)), white = lin(vec3(.95, .96, .96)), trim = lin(vec3(1., .79, .54));
  bool head = y > 1.56 && ax < .2, foot = y < .2 && ax < .3;
  float on1 = edge(0., vCloth), cloth = (head || ax > .3) ? 0. : on1, hair = head ? on1 : 0.;
  float soft = 1., gloss = .12, fuzz = 0.;
  vec3 c = body;
  if (foot) {
    float shoe = cloth, sock = edge(-.0285, vCloth) * (1. - shoe), sole = 1. - edge(.0205, y);
    c = mix(c, white * .82, sock); c = mix(c, trim, sock * (1. - edge(-.018, vCloth)) * edge(-.0225, vCloth));
    vec3 up = ink * 1.5;
    float lace = edge(.022, z) * (1. - edge(.088, z)) * (1. - edge(.021 - (z - .02) * .06, abs(ax - .1055))) * edge(.05, y);
    up = mix(up, white * .8, lace * step(.5, fract(z / .0135)));
    up = mix(up, trim, edge(-.034 + y * .5, z) * (1. - edge(-.020 + y * .5, z)) * (1. - edge(.066, y)) * edge(.0225, y));
    c = mix(c, up, shoe); c = mix(c, white * .9, sole); soft *= 1. - max(shoe, sock); fuzz = sock; gloss = mix(gloss, .3, shoe);
  } else if (cloth > 0.) {
    float low = 1. - step(1.14, y);
    vec3 k = mix(ink * 1.15, ink * 1.75, low);
    // Waistband, hem stitching and a fine knit.
    float d = vCloth, waist = low * step(.95, y);
    k = mix(k, trim, waist * (1. - edge(.0115, d)));
    float st = (1. - waist) * edge(.0060, d) * (1. - edge(.0078, d));
    k = mix(k, k * 2.1, st * .7);
    float fade = 1. - smoothstep(.0006, .0018, fwidth(vRest.y));
    k *= 1. + .16 * fade * sin(vRest.y * 2600.) * sin((vRest.x + vRest.z) * 2600.);
    c = mix(c, k, cloth); soft *= 1. - cloth; fuzz = cloth; gloss *= 1. - cloth;
  }
  if (head) {
    // Painted features: brows, lashes, irises and lips.
    float front = step(.05, z) * step(y, 1.735), ex = (ax - .0318) / .0132, lid = 1. - ex * ex;
    float open = edge(0., lid * mix(.0043, .0052, uFem) - abs(y - 1.6872 - lid * .0002)) * front;
    float iris = 1. - edge(.0056, length(vec2(ax - .0312, y - 1.6880))), pupil = 1. - edge(.0026, length(vec2(ax - .0312, y - 1.6880)));
    float far = smoothstep(.0032, .0070, fwidth(y)); open *= 1. - far * .7;   // small pictures: keep the eyes calm
    c = mix(c, lin(vec3(.80, .80, .79)), open); c = mix(c, lin(vec3(.20, .33, .36)), open * iris); c = mix(c, vec3(.004), open * pupil);
    float glint = 1. - edge(.0011, length(vec2(ax - .0296, y - 1.6902))); c = mix(c, vec3(1.), open * glint);
    float up = y - 1.6874 - lid * mix(.0043, .0052, uFem);
    float lash = edge(-.0008, up) * (1. - edge(mix(.0010, .0020, uFem), up)) * step(-.12, lid) * front;
    c = mix(c, ink * .6, lash * mix(.92, .35, far));
    float bx = (ax - .0125) / .034, by = mix(1.7045, 1.7065, uFem) + (bx - bx * bx * .92) * .0125, bt = mix(.0034, .0021, uFem) * smoothstep(1.06, .75, bx) * smoothstep(-.06, .06, bx);
    float brow = (1. - edge(bt, abs(y - by))) * step(.03, z) * step(0., 1.06 - bx) * step(-.06, bx);
    c = mix(c, ink * 1.3, brow * .88);
    float lx = ax / .0225, upper = 1.6225 + (1. - lx * lx) * .0068 - .0018 * smoothstep(.006, .0, ax), lower = 1.6215 - (1. - lx * lx) * mix(.0074, .0088, uFem);
    float lips = (1. - edge(upper, y)) * edge(lower, y) * step(ax, .0222) * step(.06, z);
    c = mix(c, lin(mix(vec3(.80, .66, .61), vec3(.80, .56, .53), uFem)), lips * .85);
    c = mix(c, c * .42, lips * (1. - edge(.0007, abs(y - 1.6217 - lx * lx * .0010))));
    // Hair with soft strands that run front to back.
    float a1 = atan(vRest.x, y - 1.70), fade = 1. - smoothstep(.0008, .003, fwidth(vRest.x) + fwidth(z));
    float strand = sin(a1 * 170. + sin(z * 60.) * 1.5) * .5 + sin(a1 * 67. + z * 90.) * .5;
    vec3 hc = lin(mix(vec3(.13, .125, .13), vec3(.24, .165, .135), uFem)) * (1. + strand * .34 * fade);
    hair *= mix(smoothstep(1.655, 1.725, y) * .92 + .08, 1., uFem);   // short back and sides
    c = mix(c, hc, hair); soft *= 1. - hair; gloss = mix(mix(gloss, .85, open), .30, hair);
  }
  // Muscle colour: pale > yellow > orange > red as the load rises.
  float t = clamp(vHeat, 0., 1.);
  vec3 hot = mix(lin(vec3(1., .82, .50)), lin(vec3(.98, .59, .36)), smoothstep(.30, .62, t));
  hot = mix(hot, lin(vec3(.88, .28, .24)), smoothstep(.62, .95, t));
  float on = smoothstep(.06, .24, t);
  // Fibre lines along the muscle, drawn only while they are wide enough to see.
  float fw = fwidth(vFib), f1 = sin(vFib * 1450. + sin(y * 90.) * .5), f2 = sin(vFib * 3900. + 1.7);
  float fib = (f1 * .6 + f2 * .4 * (1. - smoothstep(.0003, .0009, fw))) * (1. - smoothstep(.0009, .0024, fw)) * on;
  // Under clothes the muscle only glows through the fabric.
  float wear = foot || head ? 0. : cloth, show = on * mix(1., .50 * smoothstep(.24, .75, t), wear);
  hot = mix(hot, lin(vec3(.95, .42, .30)), wear * smoothstep(.75, .4, t));
  hot *= 1. + fib * .17 * (1. - wear);
  c = mix(c, hot * mix(1., .86, wear), show); soft = mix(soft, .6, on * (1. - wear)); fuzz *= 1. - show * .5; gloss = mix(gloss, .26 + fib * .1, on * (1. - wear));
  vec3 col = lit2(c, n, vPos, vAO, shade(vSh), gloss, show, soft, fuzz);
  col = mix(col, pow(hot, vec3(1. / 2.2)), show * mix(.16, .06, wear));
  // Marked joints: a soft coral patch around a point of the resting body, on both sides.
  float sp = 0.; for (int k = 0; k < 6; k++) if (uSpot[k].w > 0.) sp = max(sp, uSpot[k].w * smoothstep(1., .25, length(vec3(ax, y, z) - uSpot[k].xyz) / .1));
  o = vec4(mix(col, vec3(.93, .36, .30) * (.62 + .38 * dot(col, vec3(.5))), sp), 1.);
}`;
  const VS_PROP = `#version 300 es
precision highp float;
layout(location=0) in vec3 aPos; layout(location=1) in vec3 aNor; layout(location=2) in vec3 aCol;
uniform mat4 uVP, uLight, uModel; out vec3 vPos, vNor, vCol; out vec4 vSh;
void main() { vPos = (uModel * vec4(aPos, 1.)).xyz; vNor = mat3(uModel) * aNor; vCol = aCol; vSh = uLight * vec4(vPos + vNor * .006, 1.); gl_Position = uVP * vec4(vPos, 1.); }`;
  const FS_PROP = `#version 300 es
precision highp float;
in vec3 vPos, vNor, vCol; in vec4 vSh; out vec4 o;
${LIGHT}
void main() { o = vec4(lit(lin(vCol), normalize(vNor), vPos, 1., shade(vSh), vCol.r > .5 ? .9 : .35, 0.), 1.); }`;
  // The floor is a painted sports court; its lines make the rotation readable.
  const FS_FLOOR = `#version 300 es
precision highp float;
in vec3 vPos, vNor, vCol; in vec4 vSh; out vec4 o;
uniform vec3 uBg; uniform float uMat, uAr;
${LIGHT}
float line(float d, float w) { float f = fwidth(d); return 1. - smoothstep(w - f, w + f, abs(d)); }
void main() {
  vec2 p = vPos.xz; float r = length(p - vec2(0., -.05));
  float paint = line(r - 1.42, .022);
  vec3 c = mix(uBg, uBg * .91, 1. - smoothstep(1.40, 1.44, r));
  c = mix(c, vec3(.93, .98, .98), paint * .34);
  vec2 mp = uMat > 1.5 ? vec2(p.y, p.x - .10) : p;
  vec2 q = abs(mp - vec2(0., -.10)) - vec2(.37, .99) + .05; float m = length(max(q, 0.)) + min(max(q.x, q.y), 0.) - .05;
  float inMat = (1. - smoothstep(-.004, .004, m)) * min(uMat, 1.);
  c = mix(c, vec3(.10, .23, .27), inMat);
  c = mix(c, vec3(1., .79, .54), line(m + .035, .006) * inMat);
  float sh = shade(vSh);
  c *= mix(vec3(.62, .66, .68), vec3(1.), sh);
  o = vec4(mix(c, uBg, smoothstep(1.9, 3.6, r)), 1.);
  // In AR the real floor shows through; only the mat and the shadow are drawn.
  if (uAr > .5) o = mix(vec4(0., 0., 0., (1. - shade(vSh)) * .42 * (1. - smoothstep(1.6, 2.6, r))), vec4(c, 1.), inMat);
}`;
  const VS_DEPTH = `#version 300 es
precision highp float;
layout(location=0) in vec3 aPos; layout(location=3) in vec4 aBone; layout(location=4) in vec4 aBW;
uniform mat4 uVP; ${SKIN}
void main() { vec4 r, d; dq(aBone, aBW, r, d); gl_Position = uVP * vec4(place(r, d, vec3(aPos.x * 2. - 1., aPos.y * 2. - .1, aPos.z * 2. - 1.)), 1.); }`;
  const VS_DEPTH_PROP = `#version 300 es
precision highp float;
layout(location=0) in vec3 aPos; uniform mat4 uVP, uModel; void main() { gl_Position = uVP * uModel * vec4(aPos, 1.); }`;
  const FS_NONE = `#version 300 es
precision mediump float; out vec4 o; void main() { o = vec4(1.); }`;

  // ---- matrices (column major)
  const mmul = (a, b) => { const o = new Float32Array(16); for (let c = 0; c < 4; c++) for (let r = 0; r < 4; r++) for (let k = 0; k < 4; k++) o[c * 4 + r] += a[k * 4 + r] * b[c * 4 + k]; return o; };
  function lookAt(e, t, upHint) {
    const z = V.norm(V.sub(e, t)), x = V.norm(V.cross(upHint, z)), y = V.cross(z, x);
    return new Float32Array([x[0], y[0], z[0], 0, x[1], y[1], z[1], 0, x[2], y[2], z[2], 0, -V.dot(x, e), -V.dot(y, e), -V.dot(z, e), 1]);
  }
  const IDENT = new Float32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);

  // ---- props: turned profiles built in code
  function lathe(profile, sides, col, faceted) {
    // profile: [along, radius] pairs; axis is +Z.
    const out = [];
    const pt = (a, r, i) => { const t = (i + 0.5) / sides * Math.PI * 2; return [Math.cos(t) * r, Math.sin(t) * r, a]; };
    for (let j = 0; j < profile.length - 1; j++) {
      const [a0, r0] = profile[j], [a1, r1] = profile[j + 1], l = Math.hypot(a1 - a0, r1 - r0) || 1;
      const nz = -(r1 - r0) / l, nr = (a1 - a0) / l;
      for (let i = 0; i < sides; i++) {
        const nrm = k => { const t = (k + 0.5) / sides * Math.PI * 2; return [Math.cos(t) * nr, Math.sin(t) * nr, nz]; };
        const n0 = faceted ? nrm(i + 0.5) : nrm(i), n1 = faceted ? n0 : nrm(i + 1);
        const A = pt(a0, r0, i), B = pt(a0, r0, i + 1), C = pt(a1, r1, i + 1), D = pt(a1, r1, i);
        [[A, n0], [B, n1], [C, n1], [A, n0], [C, n1], [D, n0]].forEach(v => out.push(...v[0], ...v[1], ...col));
      }
    }
    return out;
  }
  const STEEL = [0.74, 0.77, 0.84], RUBBER = [0.10, 0.185, 0.215], YEL = [1, 0.79, 0.54];
  function dumbbell() {
    let v = lathe([[-0.07, 0.0145], [0, 0.0165], [0.07, 0.0145]], 16, STEEL);
    [-1, 1].forEach(s => {
      const p = [[0.062, 0], [0.062, 0.044], [0.070, 0.053], [0.120, 0.053], [0.129, 0.043], [0.129, 0]].map(q => [q[0] * s, q[1]]);
      v = v.concat(lathe(s > 0 ? p : p.reverse(), 6, RUBBER, true));
      const c = [[0.129, 0.026], [0.1305, 0.026], [0.1305, 0]].map(q => [q[0] * s, q[1]]);
      v = v.concat(lathe(s > 0 ? c : c.reverse(), 20, YEL));
    });
    return v;
  }
  function barbell() {
    let v = lathe([[-0.60, 0.0135], [0.60, 0.0135]], 16, STEEL);
    [-1, 1].forEach(s => {
      const both = (p, n, c) => { const q = p.map(a => [a[0] * s, a[1]]); v = v.concat(lathe(s > 0 ? q : q.reverse(), n, c)); };
      both([[0.56, 0], [0.56, 0.036], [0.575, 0.036], [0.575, 0.024], [0.80, 0.024], [0.80, 0]], 20, STEEL);
      both([[0.580, 0], [0.580, 0.075], [0.586, 0.082], [0.586, 0.185], [0.580, 0.195], [0.580, 0.219], [0.586, 0.225], [0.624, 0.225], [0.630, 0.219], [0.630, 0.195], [0.624, 0.185], [0.624, 0.082], [0.630, 0.075], [0.630, 0]], 48, RUBBER);
      both([[0.6242, 0.150], [0.6262, 0.150], [0.6262, 0.166], [0.6242, 0.166]], 48, YEL);
      both([[0.635, 0], [0.635, 0.040], [0.665, 0.040], [0.665, 0]], 20, YEL);
    });
    return v;
  }

  function box(c, h, col) {
    const out = [];
    for (let a = 0; a < 3; a++) for (const s of [-1, 1]) {
      const n = [0, 0, 0]; n[a] = s; const b = (a + 1) % 3, d = (a + 2) % 3;
      [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]].forEach(k => {
        const p = c.slice(); p[a] += s * h[a]; p[b] += k[0] * h[b]; p[d] += k[1] * h[d]; out.push(...p, ...n, ...col);
      });
    }
    return out;
  }
  const turnX = v => { const o = v.slice(); for (let i = 0; i < v.length; i += 9) for (const k of [0, 3]) { o[i + k] = v[i + k + 2]; o[i + k + 2] = -v[i + k]; } return o; };
  const moved = (v, d) => { const o = v.slice(); for (let i = 0; i < v.length; i += 9) for (let k = 0; k < 3; k++) o[i + k] += d[k]; return o; };
  /** A round bar bent along points in the XY plane. */
  function tube(path, r, sides, col) {
    const out = [], ring = path.map((p, i) => {
      const a = path[Math.max(0, i - 1)], b = path[Math.min(path.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]), n = [(a[1] - b[1]) / l, (b[0] - a[0]) / l];
      return Array.from({ length: sides + 1 }, (_, k) => { const t = k / sides * Math.PI * 2, c = Math.cos(t), s = Math.sin(t); return [p[0] + n[0] * r * c, p[1] + n[1] * r * c, -r * s, n[0] * c, n[1] * c, -s]; });
    });
    for (let i = 0; i < ring.length - 1; i++) for (let k = 0; k < sides; k++) [ring[i][k], ring[i][k + 1], ring[i + 1][k + 1], ring[i][k], ring[i + 1][k + 1], ring[i + 1][k]].forEach(v => out.push(...v, ...col));
    return out;
  }
  /** Hangs from the middle of its handle, which lies along X at the origin. */
  function kettlebell() {
    const up = v => { const o = v.slice(); for (let i = 0; i < v.length; i += 9) for (const k of [0, 3]) { o[i + k + 1] = v[i + k + 2]; o[i + k + 2] = -v[i + k + 1]; } return o; };
    const R = 0.098, y = -0.178, ball = [[y - 0.088, 0], [y - 0.088, 0.046]], arch = [];
    for (let i = 0; i <= 14; i++) { const a = -1.08 + i / 14 * 2.38; ball.push([y + Math.sin(a) * R, Math.cos(a) * R]); }
    ball.push([y + R * 0.985, 0]);
    for (let i = 0; i <= 18; i++) { const a = Math.PI * (1.16 - i / 18 * 1.32), q = v => Math.sign(v) * Math.pow(Math.abs(v), 0.62); arch.push([q(Math.cos(a)) * 0.078, -0.062 + q(Math.sin(a)) * 0.062]); }
    arch.unshift([-0.056, -0.125]); arch.push([0.056, -0.125]);
    return [].concat(up(lathe(ball, 28, RUBBER)), up(lathe([[y - 0.012, R + 0.0008], [y + 0.012, R + 0.0008]], 28, YEL)), tube(arch, 0.0155, 12, STEEL));
  }
  function bench() {
    return [].concat(
      box([0, 0.398, -0.32], [0.135, 0.030, 0.49], RUBBER), box([0, 0.364, -0.32], [0.125, 0.006, 0.48], YEL),
      box([0, 0.340, -0.32], [0.030, 0.020, 0.44], STEEL),
      box([0, 0.180, -0.70], [0.025, 0.145, 0.025], STEEL), box([0, 0.180, 0.06], [0.025, 0.145, 0.025], STEEL),
      box([0, 0.020, -0.70], [0.230, 0.020, 0.030], STEEL), box([0, 0.020, 0.06], [0.110, 0.020, 0.030], STEEL));
  }
  function pullupBar() {
    let v = moved(turnX(lathe([[-0.74, 0], [-0.74, 0.016], [0.74, 0.016], [0.74, 0]], 16, STEEL)), [0, 2.198, 0]);
    [-1, 1].forEach(s => { v = v.concat(
      box([0.74 * s, 1.12, 0], [0.028, 1.12, 0.028], RUBBER), box([0.74 * s, 0.02, 0], [0.035, 0.02, 0.38], RUBBER),
      box([0.74 * s, 0.02, 0.385], [0.037, 0.022, 0.012], YEL), box([0.74 * s, 0.02, -0.385], [0.037, 0.022, 0.012], YEL)); });
    return v;
  }

  // Joints that can be marked: the bone they sit on and a small step away from it.
  const SPOTS = { boyun: ['neck', [0, 0.02, -0.03]], omuz: ['L_uarm0', [0.02, 0, 0]], bilek: ['L_hand', [0, 0, 0]], bel: ['spine', [0, 0, -0.1]], diz: ['L_shin', [0, 0, 0.03]], ayak: ['L_foot', [0, 0, 0]] };

  class Viewer {
    /**
     * @param {HTMLCanvasElement} canvas
     * @param {{bodies: {m: object, f: object}, kind?: string, background?: string, reducedMotion?: boolean}} opts bodies = data/body-m.json, data/body-f.json
     */
    constructor(canvas, opts) {
      const gl = canvas.getContext('webgl2', { antialias: true, alpha: !!opts.bare, premultipliedAlpha: true, powerPreference: 'high-performance' });
      if (!gl) throw new Error('webgl2-unavailable');
      this.bare = !!opts.bare; this.canvas = canvas; this.gl = gl; this.bodies = opts.bodies; this.kind = opts.bodies[opts.kind] ? opts.kind : 'm'; this.body = this.bodies[this.kind];
      this.solve = P.createSolver(this.body.bones);
      this.setBackground(opts.background || '#2F626D');
      this.heat = new Float32Array(16); this.heatGoal = new Float32Array(16);
      this.cam = { yaw: 30, pitch: 8, dist: 5, target: [0, 0.9, 0] };
      this.goal = Object.assign({}, this.cam);
      this.zoom = 1; this.speed = 1; this.phase = 0; this.cycle = 0; this.spin = 20; // degrees per second
      this.playing = true; this.autoRotate = !opts.reducedMotion; this.insets = { top: 0, bottom: 0 };
      this.listeners = {}; this.dirty = true; this.dq = new Float32Array(58 * 4);
      this.maxDpr = 2; this.pace = [0, 0];
      this._setup(); this._gestures();
      this.showIdle(true);
      canvas.addEventListener('webglcontextlost', e => { e.preventDefault(); this.lost = true; });
      canvas.addEventListener('webglcontextrestored', () => { this.lost = false; this._setup(); this.dirty = true; });
      if (root.ResizeObserver) new ResizeObserver(() => { this._fit(true); this.dirty = true; }).observe(canvas);
      let last = performance.now();
      const loop = now => { const raw = (now - last) / 1000; last = now; this._pace(raw); this._tick(Math.min(0.05, raw)); this.raf = requestAnimationFrame(loop); };
      this.raf = requestAnimationFrame(loop);
    }

    on(name, fn) { (this.listeners[name] = this.listeners[name] || []).push(fn); return this; }
    _emit(name, data) { (this.listeners[name] || []).forEach(f => f(data)); }

    // ---- public controls
    /** 'm' or 'f' */
    setBody(kind) {
      if (!this.bodies[kind] || kind === this.kind) return;
      this.kind = kind; this.body = this.bodies[kind]; this.solve = P.createSolver(this.body.bones); this.mix = null; this.frame = null;
      this._loadBody(); this._bounds(); this._fit(true); this._pose(); this.dirty = true;
    }
    setBackground(hex) { const n = parseInt(hex.slice(1), 16); this.bg = [(n >> 16) / 255, (n >> 8 & 255) / 255, (n & 255) / 255]; this.dirty = true; }
    setInsets(top, bottom) { this.insets = { top, bottom }; this._fit(true); this.dirty = true; }
    play() { this.playing = true; this._emit('state', this.playing); }
    pause() { this.playing = false; this._emit('state', this.playing); }
    setSpeed(s) { this.speed = Math.max(0.1, Math.min(3, +s || 1)); }
    /** Back to the start of the first repetition, blending from wherever the body is. */
    restart() { if (this.frame) this.mix = { from: this._copy(this.frame), t: 0 }; this.phase = 0; this.cycle = 0; this.dirty = true; this._phase(); }
    /** Shows the other side of a one-sided hold; "hold" stops the automatic change of sides. */
    setSide(other, hold) {
      this.holdSide = !!hold; if (!!other === this.other) return;
      if (this.frame) this.mix = { from: this._copy(this.frame), t: 0 }; this.other = !!other; this.dirty = true;
    }
    seek(phase) { this.phase = Math.max(0, Math.min(0.9999, +phase || 0)); this.mix = null; this.dirty = true; this._phase(); }
    setAutoRotate(on) { this.autoRotate = !!on; this._emit('rotate', this.autoRotate); }
    /** Marks joints on the body: names from SPOTS, for example ['diz', 'bel']. */
    setSpots(names) { this.spots = (names || []).filter(n => SPOTS[n]).slice(0, 6); this.dirty = true; }
    /** 'front' | 'side' | 'back' | 'top' */
    setView(name) {
      const v = { front: [0, 6], side: [90, 6], back: [180, 6], top: [this.goal.yaw, 72] }[name];
      if (!v) return;
      this.setAutoRotate(false);
      this.goal.yaw = this.cam.yaw + ((v[0] - this.cam.yaw) % 360 + 540) % 360 - 180; this.goal.pitch = v[1]; this.dirty = true;
    }
    setMuscles(map) { this.body.muscles.forEach((m, i) => { this.heatGoal[i] = (map && map[m]) || 0; }); this.dirty = true; }

    setExercise(ex, instant) {
      if (!instant && this.frame) this.mix = { from: this._copy(this.frame), t: 0 };
      this.ex = ex; this.clip = P.compile(ex.motion); this.phase = 0; this.cycle = 0; this.other = false; this.holdSide = false;
      this.props = ex.motion.props || [];
      this.setMuscles(ex.muscles);
      this._bounds(); this._fit(!!instant);
      this.goal.yaw = this.cam.yaw + ((ex.motion.camera.yaw - this.cam.yaw) % 360 + 540) % 360 - 180; this.goal.pitch = 9;
      if (instant) { Object.assign(this.cam, this.goal); this.heat.set(this.heatGoal); }
      this.zoom = 1; this.dirty = true; this._phase();
    }
    /** Swaps the motion of the same exercise, for example its wrong form, without losing the moment. */
    setVariant(motion) {
      if (this.frame) this.mix = { from: this._copy(this.frame), t: 0 };
      this.clip = P.compile(motion); this._bounds(); this._fit();
      this.goal.yaw = this.cam.yaw + ((motion.camera.yaw - this.cam.yaw) % 360 + 540) % 360 - 180; this.goal.pitch = 9; this.dirty = true;
    }
    /** How the figure stands while no exercise is shown (data/moods.json); nothing: at ease. */
    setMood(motion) { if ((motion || null) === (this.mood || null)) return; this.mood = motion || null; if (!this.ex.id) this.showIdle(); }
    showIdle(instant) {
      this.setExercise({ id: null, muscles: {}, motion: this.mood || { duration: 4.5, camera: { yaw: 24 }, props: [],
        base: { foot: [0.15, 0, 0.11], footYaw: 12, knee: [0.15, 0, 1], armMode: 'fk', aim: [0.33, -1, -0.02], bend: [-0.1, 0, 1], flex: 16, palm: [-1, 0, -0.25], curl: 24 },
        keys: [{ t: 0, pelvis: [0, 0.9225, 0], spine: -2, effort: 1 }, { t: 0.5, pelvis: [0, 0.924, 0], spine: -3.6, head: 1, effort: 1 }] } }, instant);
    }

    /** Muscle id under a point of the canvas (CSS pixels), or null. */
    pick(x, y) {
      const gl = this.gl, w = Math.max(1, this.canvas.clientWidth), h = Math.max(1, this.canvas.clientHeight);
      const fb = gl.createFramebuffer(), tex = gl.createTexture(), rb = gl.createRenderbuffer();
      gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, tex); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA8, w, h, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
      gl.bindRenderbuffer(gl.RENDERBUFFER, rb); gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH_COMPONENT16, w, h);
      gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0);
      gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, rb);
      gl.viewport(0, 0, w, h); gl.clearColor(0, 0, 0, 1); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
      this._drawBody(this._viewProj(w / h, h, this.cam), true);
      const px = new Uint8Array(4); gl.readPixels(Math.round(x), Math.round(h - y), 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.deleteFramebuffer(fb); gl.deleteTexture(tex); gl.deleteRenderbuffer(rb);
      gl.activeTexture(gl.TEXTURE0); this.dirty = true;
      return px[0] ? this.body.muscles[px[0] - 1] : null;
    }

    /** Joint near a point of the canvas (CSS pixels), or null. The lower back is left to pick(), it lies behind the belly. */
    pickSpot(x, y) {
      const w = Math.max(1, this.canvas.clientWidth), h = Math.max(1, this.canvas.clientHeight), m = this._viewProj(w / h, h, this.cam); let best = null, near = 1;
      for (const name in SPOTS) if (name !== 'bel') for (const side of ['L_', 'R_']) {
        const i = this.body.bones.findIndex(b => b.name === SPOTS[name][0].replace('L_', side)), p = this.frame.pos[i];
        const at = r => m[r] * p[0] + m[4 + r] * p[1] + m[8 + r] * p[2] + m[12 + r], q = at(3), d = Math.hypot((at(0) / q + 1) * w / 2 - x, (1 - at(1) / q) * h / 2 - y);
        const size = d / (0.1 * h / 2 / Math.tan(FOV / 2) / q); if (size < near) { near = size; best = name; }
      }
      return best;
    }

    /** Draws one still of an exercise into a 2D canvas (menu thumbnails). */
    still(ex, phase, target, background) {
      const keep = {}; ['ex', 'clip', 'phase', 'cycle', 'props', 'mix', 'frame', 'box', 'bg', 'zoom', 'insets', 'other', 'holdSide', 'spots'].forEach(k => { keep[k] = this[k]; });
      const cam = Object.assign({}, this.cam), goal = Object.assign({}, this.goal), heat = this.heat.slice(), hg = this.heatGoal.slice();
      const cw = this.canvas.width, ch = this.canvas.height; this.pace = [0, 0];
      this.setBackground(background); this.insets = { top: 0, bottom: 0 }; this.spots = [];
      this.canvas.width = target.width; this.canvas.height = target.height; this.aspect = target.width / target.height;
      this.setExercise(ex, true); this.phase = phase; this._bounds(phase); this._fit(true);  this._pose(); this._render(true);
      target.getContext('2d').drawImage(this.canvas, 0, 0);
      this.aspect = 0; Object.assign(this, keep); this.cam = cam; this.goal = goal; this.heat = heat; this.heatGoal = hg;
      this.canvas.width = cw; this.canvas.height = ch; this.dirty = true;
    }

    // ---- internals
    _copy(f) { return { q: f.q.map(a => a.slice()), pos: f.pos.map(a => a.slice()), grips: f.grips.map(g => ({ pos: g.pos.slice(), axis: g.axis.slice() })) }; }
    _solveAt(phase, cycle) {
      let p = P.sample(this.clip, phase);
      if ((this.clip.alternate && cycle % 2) !== !!this.other) p = P.flip(p);
      this.effort = p.effort;
      return this.solve(p, this.clip.flags);
    }
    _pose() {
      const f = this._solveAt(this.phase, this.cycle);
      if (this.mix) {
        const m = this.mix, t = m.t * m.t * (3 - 2 * m.t);
        const lerp = (a, b) => a.map((v, i) => v + (b[i] - v) * t);
        const slerp = (a, b) => { const s = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3] < 0 ? -1 : 1; const q = a.map((v, i) => v * (1 - t) + b[i] * s * t), l = Math.hypot(...q) || 1; return q.map(v => v / l); };
        this.frame = { q: f.q.map((q, i) => slerp(m.from.q[i], q)), pos: f.pos.map((p, i) => lerp(m.from.pos[i], p)), grips: f.grips.map((g, i) => ({ pos: lerp(m.from.grips[i].pos, g.pos), axis: V.norm(lerp(m.from.grips[i].axis, g.axis)) })) };
      } else this.frame = this._copy(f);
      const bones = this.body.bones;
      for (let i = 0; i < bones.length; i++) {
        const q = this.frame.q[i], t = V.sub(this.frame.pos[i], V.qrot(q, bones[i].pos)), d = V.qmul([t[0], t[1], t[2], 0], q), o = i * 8;
        for (let k = 0; k < 4; k++) { this.dq[o + k] = q[k]; this.dq[o + 4 + k] = d[k] / 2; }
      }
    }
    _bounds(only) {
      let lo = [9, 0, 9], hi = [-9, 0.3, -9];
      const both = (this.clip.alternate || this.clip.swap) && only === undefined;
      const grow = (p, r) => {
        for (let k = 0; k < 3; k++) { lo[k] = Math.min(lo[k], p[k] - r); hi[k] = Math.max(hi[k], p[k] + r); }
        if (both) { lo[0] = Math.min(lo[0], -p[0] - r); hi[0] = Math.max(hi[0], -p[0] + r); }
      };
      for (let i = 0; i < 16; i++) {
        const f = this._solveAt(only === undefined ? i / 16 : only, 0);
        f.pos.forEach((p, j) => grow(p, this.body.bones[j].name === 'head' ? 0.2 : 0.09));
        f.grips.forEach(g => grow(g.pos, this.props.includes('barbell') ? 0.23 : this.props.includes('kettlebell') ? 0.2 : 0.1));
      }
      if (this.ex.motion.bench !== undefined) grow([0.4, 0.3, this.ex.motion.bench], 0.13);
      if (this.props.includes('pullup-bar')) hi[1] = Math.max(hi[1], 2.28);
      if (this.props.includes('boxes')) this.ex.motion.boxes.forEach(([b, h]) => { grow(V.add(b, h), 0); grow(V.sub(b, h), 0); });
      lo[1] = 0;
      const c = [(lo[0] + hi[0]) / 2, hi[1] / 2, (lo[2] + hi[2]) / 2];
      let r = Math.hypot(Math.max((hi[0] - lo[0]) / 2, 0.3), (hi[2] - lo[2]) / 2 * 0.96);
      if (this.props.includes('barbell') || this.props.includes('pullup-bar')) r = Math.max(r, 0.8);
      this.box = { c, r, h: hi[1] / 2 };
    }
    _size() { return [this.canvas.clientWidth || 1, this.canvas.clientHeight || 1]; }
    _fit(instant) {
      if (!this.box) return;
      const [w, h] = this._size(), aspect = this.aspect || w / h, usable = this.aspect ? 1 : Math.max(0.3, 1 - (this.insets.top + this.insets.bottom) / h);
      const ty = Math.tan(FOV / 2) * usable, tx = Math.tan(FOV / 2) * aspect;
      this.goal.dist = Math.max((this.box.h + 0.06) / ty, this.box.r / tx) + this.box.r * 0.45;
      this.goal.target = this.box.c.slice();
      if (instant) { this.cam.dist = this.goal.dist; this.cam.target = this.goal.target.slice(); }
    }
    _tick(dt) {
      if (this.lost || !this.canvas.clientWidth) return;
      const c = this.cam, g = this.goal, k = 1 - Math.exp(-dt * 7);
      let moving = false;
      if (this.autoRotate && !this.drag) { g.yaw += dt * this.spin; moving = true; }
      ['yaw', 'pitch', 'dist'].forEach(n => { const d = g[n] - c[n]; if (Math.abs(d) > 1e-3) { c[n] += d * k; moving = true; } });
      for (let i = 0; i < 3; i++) c.target[i] += (g.target[i] - c.target[i]) * k;
      for (let i = 0; i < 16; i++) { const d = this.heatGoal[i] - this.heat[i]; if (Math.abs(d) > 1e-3) { this.heat[i] += d * k; moving = true; } }
      if (this.mix) { this.mix.t += dt / 0.6; if (this.mix.t >= 1) this.mix = null; moving = true; }
      if (this.playing) {
        if (!this.mix) { this.phase += dt * this.speed / this.clip.duration; if (this.phase >= 1) { this.phase -= 1; this.cycle++; if (this.clip.swap && !this.holdSide && this.cycle % this.clip.swap === 0) this.setSide(!this.other); this._emit('cycle', this.cycle); } }
        this._phase(); moving = true;
      }
      if (moving || this.dirty) { this.dirty = false; this._pose(); this._render(); }
    }
    _phase() { this._emit('phase', this.phase); }
    /** Draws fewer pixels on a phone that cannot keep up. */
    _pace(dt) {
      const p = this.pace; if (dt > 0.2) { p[0] = p[1] = 0; return; }
      p[0] += dt; if (++p[1] < 60) return;
      if (p[0] / p[1] > 0.029 && this.maxDpr > 1) { this.maxDpr -= 0.5; this.dirty = true; }
      p[0] = p[1] = 0;
    }

    _setup() {
      const gl = this.gl;
      const prog = (vs, fs) => {
        const p = gl.createProgram();
        [[gl.VERTEX_SHADER, vs], [gl.FRAGMENT_SHADER, fs]].forEach(([t, src]) => {
          const s = gl.createShader(t); gl.shaderSource(s, src); gl.compileShader(s);
          if (!gl.getShaderParameter(s, gl.COMPILE_STATUS) && !gl.isContextLost()) throw new Error(gl.getShaderInfoLog(s));
          gl.attachShader(p, s);
        });
        gl.linkProgram(p);
        const u = {}; const n = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS) || 0;
        for (let i = 0; i < n; i++) { const a = gl.getActiveUniform(p, i).name.replace('[0]', ''); u[a] = gl.getUniformLocation(p, a); }
        return { p, u };
      };
      this.pBody = prog(VS_BODY, FS_BODY); this.pProp = prog(VS_PROP, FS_PROP); this.pFloor = prog(VS_PROP, FS_FLOOR);
      this.pDepth = prog(VS_DEPTH, FS_NONE); this.pDepthProp = prog(VS_DEPTH_PROP, FS_NONE);
      this.bodyParts = {}; this._loadBody();
      const mesh = data => {
        const vao = gl.createVertexArray(); gl.bindVertexArray(vao);
        gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array(data), gl.STATIC_DRAW);
        for (let i = 0; i < 3; i++) { gl.enableVertexAttribArray(i); gl.vertexAttribPointer(i, 3, gl.FLOAT, false, 36, i * 12); }
        return { vao, n: data.length / 9 };
      };
      const f = 4, F = []; [[-f, -f], [-f, f], [f, f], [-f, -f], [f, f], [f, -f]].forEach(p => F.push(p[0], 0, p[1], 0, 1, 0, 1, 1, 1));
      this.meshFloor = mesh(F); this.meshDumb = mesh(dumbbell()); this.meshBar = mesh(barbell()); this.meshBench = mesh(bench()); this.meshPull = mesh(pullupBar()); this.meshKettle = mesh(kettlebell());
      // MENTALITY FIT: cable, straight bar, ball, foot plate and fixed boxes (motion.boxes).
      this._mesh = mesh;
      this.meshCable = mesh(lathe([[0, 0.006], [1, 0.006]], 8, RUBBER)); this.meshStick = mesh(lathe([[-0.45, 0], [-0.45, 0.014], [0.45, 0.014], [0.45, 0]], 16, STEEL));
      this.meshBall = mesh(lathe(Array.from({ length: 15 }, (_, i) => { const a = -Math.PI / 2 + i / 14 * Math.PI; return [Math.sin(a) * 0.125, Math.cos(a) * 0.125]; }), 28, RUBBER));
      this.meshPlate = mesh(box([0, 0, 0], [0.32, 0.018, 0.2], YEL)); this.boxes = new Map();
      gl.bindVertexArray(null);
      const S = this.shadowSize = 1536;
      this.shTex = gl.createTexture(); gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, this.shTex);
      gl.texStorage2D(gl.TEXTURE_2D, 1, gl.DEPTH_COMPONENT24, S, S);
      gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_COMPARE_MODE, gl.COMPARE_REF_TO_TEXTURE); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_COMPARE_FUNC, gl.LEQUAL);
      [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]].forEach(a => gl.texParameteri(gl.TEXTURE_2D, a[0], a[1]));
      this.shFb = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, this.shFb);
      gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, this.shTex, 0);
      gl.drawBuffers([gl.NONE]); gl.readBuffer(gl.NONE); gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.enable(gl.DEPTH_TEST); gl.enable(gl.CULL_FACE);
    }

    _loadBody() {
      const gl = this.gl; if (this.bodyParts[this.kind]) { this.parts = this.bodyParts[this.kind]; return; }
      this.parts = this.bodyParts[this.kind] = root.HR.mesh.unpack(this.body).parts.map(p => {
        const vao = gl.createVertexArray(); gl.bindVertexArray(vao);
        gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, p.vert, gl.STATIC_DRAW);
        [[0, 3, gl.UNSIGNED_SHORT, true, 0], [1, 2, gl.UNSIGNED_BYTE, true, 6], [2, 3, gl.BYTE, true, 8], [7, 1, gl.UNSIGNED_BYTE, true, 11], [3, 4, gl.UNSIGNED_BYTE, false, 12], [4, 4, gl.UNSIGNED_BYTE, true, 16], [5, 4, gl.UNSIGNED_BYTE, false, 20], [6, 4, gl.UNSIGNED_BYTE, true, 24]]
          .forEach(a => { gl.enableVertexAttribArray(a[0]); gl.vertexAttribPointer(a[0], a[1], a[2], a[3], 28, a[4]); });
        gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, p.index, gl.STATIC_DRAW);
        gl.bindVertexArray(null); return { vao, n: p.index.length };
      });
    }
    _drawParts() { const gl = this.gl; this.parts.forEach(p => { gl.bindVertexArray(p.vao); gl.drawElements(gl.TRIANGLES, p.n, gl.UNSIGNED_SHORT, 0); }); }

    _viewProj(aspect, cssH, c) {
      if (this.ar) { this.eye = this.ar.eye; return this.ar.vp; }
      const y = c.yaw * RAD, p = c.pitch * RAD, d = c.dist / this.zoom;
      this.eye = V.add(c.target, [Math.sin(y) * Math.cos(p) * d, Math.sin(p) * d, Math.cos(y) * Math.cos(p) * d]);
      const f = 1 / Math.tan(FOV / 2), n = 0.3, r = 30, off = this.aspect ? 0 : (this.insets.bottom - this.insets.top) / cssH;
      // "off" slides the picture so overlays at the top and bottom stay clear.
      const proj = new Float32Array([f / aspect, 0, 0, 0, 0, f, 0, 0, 0, -off, (r + n) / (n - r), -1, 0, 0, 2 * r * n / (n - r), 0]);
      return mmul(proj, lookAt(this.eye, c.target, [0, 1, 0]));
    }
    _models() {
      const out = [], f = this.frame; if (!f) return out;
      const model = (pos, ax) => { const x = V.perp([0, 1, 0], ax), y = V.cross(ax, x); return new Float32Array([...x, 0, ...y, 0, ...ax, 0, ...pos, 1]); };
      if (this.props.includes('dumbbells')) f.grips.forEach(g => out.push([this.meshDumb, model(g.pos, g.axis)]));
      if (this.props.includes('bench')) out.push([this.meshBench, IDENT]);
      // The same bench turned across, behind or in front of the figure; motion.bench is its distance.
      if (this.props.includes('bench-back') || this.props.includes('bench-front')) out.push([this.meshBench, new Float32Array([0, 0, -1, 0, 0, 1, 0, 0, 1, 0, 0, 0, 0.32, 0, this.ex.motion.bench, 1])]);
      if (this.props.includes('kettlebell')) { // swings on along the line of the arms
        const at = n => f.pos[this.body.bones.findIndex(b => b.name === n)], mid = V.mul(V.add(f.grips[0].pos, f.grips[1].pos), 0.5);
        const y = V.norm(V.sub(V.mul(V.add(at('L_uarm0'), at('R_uarm0')), 0.5), mid)), x = V.perp([1, 0, 0], y), z = V.cross(x, y);
        out.push([this.meshKettle, new Float32Array([...x, 0, ...y, 0, ...z, 0, ...mid, 1])]);
      }
      if (this.props.includes('pullup-bar')) out.push([this.meshPull, IDENT]);
      // One dumbbell held upright by its top end in both hands.
      if (this.props.includes('dumbbell-one')) out.push([this.meshDumb, model(V.add(V.mul(V.add(f.grips[0].pos, f.grips[1].pos), 0.5), [0, -0.075, 0]), [0, 0.9999, 0.014])]);
      const mo = this.ex.motion, mid = () => V.mul(V.add(f.grips[0].pos, f.grips[1].pos), 0.5);
      if (this.props.includes('bar')) out.push([this.meshStick, model(mid(), [1, 0, 0])]);
      if (this.props.includes('ball')) out.push([this.meshBall, model(mid(), [1, 0, 0])]);
      if (this.props.includes('cable')) f.grips.forEach((g, i) => {
        if (i && mo.anchor[0] === 0) return;
        let to = i ? mo.anchorR || [-mo.anchor[0], mo.anchor[1], mo.anchor[2]] : mo.anchor; if (this.other) to = [-(i ? mo.anchor : mo.anchorR || [-to[0]])[0], to[1], to[2]];
        const from = mo.anchor[0] === 0 ? mid() : g.pos, d = V.sub(to, from), l = V.len(d), m = model(from, V.norm(d)); for (let k = 8; k < 11; k++) m[k] *= l; out.push([this.meshCable, m]);
      });
      if (this.props.includes('plate')) {
        const i = this.body.bones.findIndex(b => b.name === 'L_foot'), q = f.q[i], at = V.add([0, f.pos[i][1], f.pos[i][2]], V.qrot(q, [0, -0.115, 0.07]));
        const y = V.norm([0, ...V.qrot(q, [0, 1, 0]).slice(1)]), z = V.cross([1, 0, 0], y); out.push([this.meshPlate, new Float32Array([1, 0, 0, 0, ...y, 0, ...z, 0, ...at, 1])]);
      }
      if (this.props.includes('boxes')) {
        if (!this.boxes.has(mo.boxes)) this.boxes.set(mo.boxes, this._mesh(mo.boxes.flatMap(([c, h, k]) => box(c, h, [STEEL, YEL, RUBBER][k]))));
        out.push([this.boxes.get(mo.boxes), IDENT]);
      }
      if (this.props.includes('barbell')) out.push([this.meshBar, model(mid(), mo.tilt ? V.norm(V.sub(f.grips[0].pos, f.grips[1].pos)) : [1, 0, 0])]);
      return out;
    }
    _drawBody(vp, pick) {
      const gl = this.gl, { p, u } = this.pBody, heat = new Float32Array(16), e = 0.72 + 0.28 * (this.effort === undefined ? 1 : this.effort);
      for (let i = 0; i < 16; i++) heat[i] = this.heat[i] * e;
      gl.useProgram(p); this._common(u, vp); gl.uniform4fv(u.uDQ, this.dq); gl.uniform1fv(u.uHeat, heat); gl.uniform1i(u.uPick, pick ? 1 : 0); gl.uniform1f(u.uFem, this.kind === 'f' ? 1 : 0);
      const spot = new Float32Array(24), beat = 0.86 + 0.14 * Math.sin(performance.now() / 420);
      (this.spots || []).forEach((n, i) => { const [bone, off] = SPOTS[n], p = this.body.bones.find(b => b.name === bone).pos; spot.set([Math.abs(p[0]) + off[0], p[1] + off[1], p[2] + off[2], beat], i * 4); });
      gl.uniform4fv(u.uSpot, spot);
      this._drawParts();
    }
    _common(u, vp) {
      const gl = this.gl;
      gl.uniformMatrix4fv(u.uVP, false, vp); gl.uniformMatrix4fv(u.uLight, false, this.lightVP || IDENT);
      gl.uniform3fv(u.uKey, this.key || [0, 1, 0]); gl.uniform3fv(u.uEye, this.eye); gl.uniform1i(u.uShadow, 0);
    }
    _render(noResize) {
      const gl = this.gl, cv = this.canvas, [cw, chh] = this._size();
      if (!noResize) {
        const dpr = Math.min(this.maxDpr, root.devicePixelRatio || 1), W = Math.round(cw * dpr), H = Math.round(chh * dpr);
        if (cv.width !== W || cv.height !== H) { cv.width = W; cv.height = H; }
      }
      // The key light follows the camera, like a figure on a turntable in a studio.
      const a = (this.cam.yaw - 48) * RAD; this.key = V.norm([Math.sin(a) * 0.75, 1.0, Math.cos(a) * 0.75]);
      const R = Math.max(1.15, this.box.r + 0.25), c = this.box.c, le = V.add(c, V.mul(this.key, 4));
      const ortho = new Float32Array([1 / R, 0, 0, 0, 0, 1 / R, 0, 0, 0, 0, -2 / 7, 0, 0, 0, -1.1, 1]);
      this.lightVP = mmul(ortho, lookAt(le, c, [0, 1, 0]));
      const models = this._models();
      gl.bindTexture(gl.TEXTURE_2D, null);
      gl.bindFramebuffer(gl.FRAMEBUFFER, this.shFb); gl.viewport(0, 0, this.shadowSize, this.shadowSize); gl.clear(gl.DEPTH_BUFFER_BIT);
      gl.enable(gl.POLYGON_OFFSET_FILL); gl.polygonOffset(1.5, 2);
      gl.useProgram(this.pDepth.p); gl.uniformMatrix4fv(this.pDepth.u.uVP, false, this.lightVP); gl.uniform4fv(this.pDepth.u.uDQ, this.dq);
      this._drawParts();
      gl.useProgram(this.pDepthProp.p); gl.uniformMatrix4fv(this.pDepthProp.u.uVP, false, this.lightVP);
      gl.disable(gl.CULL_FACE);
      models.forEach(([m, mat]) => { gl.uniformMatrix4fv(this.pDepthProp.u.uModel, false, mat); gl.bindVertexArray(m.vao); gl.drawArrays(gl.TRIANGLES, 0, m.n); });
      gl.disable(gl.POLYGON_OFFSET_FILL); gl.bindFramebuffer(gl.FRAMEBUFFER, null);
      gl.bindTexture(gl.TEXTURE_2D, this.shTex);
      gl.viewport(0, 0, cv.width, cv.height); gl.clearColor(...(this.bare ? [0, 0, 0, 0] : [...this.bg, 1])); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
      const vp = this._viewProj(cv.width / cv.height, chh, this.cam);
      gl.useProgram(this.pFloor.p); this._common(this.pFloor.u, vp); gl.uniformMatrix4fv(this.pFloor.u.uModel, false, IDENT);
      gl.uniform3fv(this.pFloor.u.uBg, this.bg); gl.uniform1f(this.pFloor.u.uMat, this.props.includes('mat') ? 1 : this.props.includes('mat-side') ? 2 : 0);
      gl.uniform1f(this.pFloor.u.uAr, this.ar ? 1 : 0);
      if (!this.bare || this.ar) { gl.bindVertexArray(this.meshFloor.vao); gl.drawArrays(gl.TRIANGLES, 0, this.meshFloor.n); }
      gl.useProgram(this.pProp.p); this._common(this.pProp.u, vp);
      models.forEach(([m, mat]) => { gl.uniformMatrix4fv(this.pProp.u.uModel, false, mat); gl.bindVertexArray(m.vao); gl.drawArrays(gl.TRIANGLES, 0, m.n); });
      gl.enable(gl.CULL_FACE);
      this._drawBody(vp, false);
    }

    _gestures() {
      const el = this.canvas, pts = new Map(); let moved = 0, pinch = 0;
      el.style.touchAction = 'none';
      el.addEventListener('pointerdown', e => { try { el.setPointerCapture(e.pointerId); } catch (_) { /* synthetic pointer */ } pts.set(e.pointerId, [e.clientX, e.clientY]); if (pts.size === 1) moved = 0; this.drag = true; });
      el.addEventListener('pointermove', e => {
        const p = pts.get(e.pointerId); if (!p) return;
        const dx = e.clientX - p[0], dy = e.clientY - p[1]; pts.set(e.pointerId, [e.clientX, e.clientY]);
        moved += Math.abs(dx) + Math.abs(dy);
        if (pts.size === 1 && moved > 5) {
          if (this.autoRotate) this.setAutoRotate(false);
          this.goal.yaw -= dx * 0.5; this.goal.pitch = Math.max(-2, Math.min(80, this.goal.pitch + dy * 0.35));
          this.cam.yaw -= dx * 0.3;
        } else if (pts.size === 2) {
          const [a, b] = [...pts.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]);
          if (pinch) this.zoom = Math.max(0.8, Math.min(2.6, this.zoom * d / pinch)); pinch = d;
        }
        this.dirty = true;
      });
      const end = e => {
        if (!pts.delete(e.pointerId)) return; pinch = 0;
        if (!pts.size) { this.drag = false; if (e.type === 'pointerup' && moved <= 5) { const r = el.getBoundingClientRect(); this._emit('tap', { x: e.clientX - r.left, y: e.clientY - r.top }); } }
      };
      el.addEventListener('pointerup', end); el.addEventListener('pointercancel', end);
      el.addEventListener('wheel', e => { e.preventDefault(); this.zoom = Math.max(0.8, Math.min(2.6, this.zoom * Math.exp(-e.deltaY * 0.0012))); this.dirty = true; }, { passive: false });
      el.addEventListener('keydown', e => {
        const s = { ArrowLeft: [-15, 0], ArrowRight: [15, 0], ArrowUp: [0, 10], ArrowDown: [0, -10] }[e.key]; if (!s) return;
        e.preventDefault(); this.setAutoRotate(false); this.goal.yaw += s[0]; this.goal.pitch = Math.max(-2, Math.min(80, this.goal.pitch + s[1])); this.dirty = true;
      });
    }
    destroy() { cancelAnimationFrame(this.raf); this.listeners = {}; }
  }

  root.HR.Viewer = Viewer;
})(window);
