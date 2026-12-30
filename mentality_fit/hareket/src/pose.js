/* Turns the "motion" data of an exercise into bone transforms.
   Axes: +Y up, +Z forward, +X the character's left. Metres and degrees. */
(function (root) {
  'use strict';

  // ---- small vector / quaternion helpers (quaternions are [x, y, z, w])
  const RAD = Math.PI / 180;
  const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
  const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
  const mul = (a, s) => [a[0] * s, a[1] * s, a[2] * s];
  const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
  const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
  const len = a => Math.hypot(a[0], a[1], a[2]);
  const norm = a => { const l = len(a) || 1; return [a[0] / l, a[1] / l, a[2] / l]; };
  // Part of v at right angles to the unit vector n.
  const perp = (v, n) => {
    const r = sub(v, mul(n, dot(v, n)));
    if (len(r) > 1e-4) return norm(r);
    return norm(Math.abs(n[1]) < 0.9 ? cross(n, [0, 1, 0]) : cross(n, [1, 0, 0]));
  };
  const qmul = (a, b) => [
    a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1],
    a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
    a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3],
    a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2]];
  const qconj = q => [-q[0], -q[1], -q[2], q[3]];
  const qrot = (q, v) => {
    const t = mul(cross(q, v), 2);
    return add(add(v, mul(t, q[3])), cross(q, t));
  };
  const qaxis = (axis, deg) => { const h = deg * RAD / 2, s = Math.sin(h); return [axis[0] * s, axis[1] * s, axis[2] * s, Math.cos(h)]; };
  const X = [1, 0, 0], Y = [0, 1, 0], Z = [0, 0, 1];
  const qeuler = (pitch, yaw, roll) => qmul(qaxis(Y, yaw), qmul(qaxis(X, pitch), qaxis(Z, roll)));
  const qnlerp = (a, b, t) => {
    const s = a[0] * b[0] + a[1] * b[1] + a[2] * b[2] + a[3] * b[3] < 0 ? -1 : 1;
    const q = [0, 1, 2, 3].map(i => a[i] * (1 - t) + b[i] * s * t), l = Math.hypot(...q);
    return q.map(v => v / l);
  };
  const qswing = (from, to) => {
    const c = cross(from, to), w = 1 + dot(from, to);
    if (w < 1e-5) return qaxis(perp([0, 0, 1], from), 180);
    const l = Math.hypot(c[0], c[1], c[2], w);
    return [c[0] / l, c[1] / l, c[2] / l, w / l];
  };
  // Rotation taking the pair (a, b) onto (A, B); each pair is orthonormal.
  function qframe(a, b, A, B) {
    const c = cross(a, b), C = cross(A, B), m = [];
    for (let r = 0; r < 3; r++) for (let k = 0; k < 3; k++) m.push(A[r] * a[k] + B[r] * b[k] + C[r] * c[k]);
    const t = m[0] + m[4] + m[8];
    let q;
    if (t > 0) { const s = Math.sqrt(t + 1) * 2; q = [(m[7] - m[5]) / s, (m[2] - m[6]) / s, (m[3] - m[1]) / s, s / 4]; }
    else if (m[0] > m[4] && m[0] > m[8]) { const s = Math.sqrt(1 + m[0] - m[4] - m[8]) * 2; q = [s / 4, (m[1] + m[3]) / s, (m[2] + m[6]) / s, (m[7] - m[5]) / s]; }
    else if (m[4] > m[8]) { const s = Math.sqrt(1 + m[4] - m[0] - m[8]) * 2; q = [(m[1] + m[3]) / s, s / 4, (m[5] + m[7]) / s, (m[2] - m[6]) / s]; }
    else { const s = Math.sqrt(1 + m[8] - m[0] - m[4]) * 2; q = [(m[2] + m[6]) / s, (m[5] + m[7]) / s, s / 4, (m[3] - m[1]) / s]; }
    return q;
  }

  // ---- pose fields. "sided" fields are written for the left and mirrored;
  // add an R suffix in the data (footR, handR, ...) to override the right side.
  const CENTRE = { pelvis: [0, 0.915, 0], pitch: 0, yaw: 0, roll: 0, spine: 0, twist: 0, lean: 0, head: 0, pin: [0, 0], shrug: 0, effort: 0.5 };
  const SIDED = {
    foot: [0.11, 0, 0.11], footPitch: 0, footYaw: 0, knee: [0.1, 0, 1],
    hand: [0.3, 0.9, 0], elbow: [0.3, 0, -1], fingers: [0, -1, 0], palm: [-1, 0, 0],
    aim: [0.16, -1, 0], bend: [0, 0, 1], flex: 10, curl: 20,
    legAim: [0, -1, 0], legFlex: 5, ankle: 0
  };
  const FLAGS = ['armMode', 'handSpace', 'palmMode', 'legMode'];
  const mirror = (key, v) => Array.isArray(v) ? [-v[0], v[1], v[2]] : key === 'footYaw' ? -v : v;

  function expand(o) {
    const p = {};
    for (const k in CENTRE) p[k] = o[k] === undefined ? CENTRE[k] : o[k];
    for (const k in SIDED) {
      const l = o[k] === undefined ? SIDED[k] : o[k];
      p[k + 'L'] = l;
      p[k + 'R'] = o[k + 'R'] === undefined ? mirror(k, l) : mirror(k, o[k + 'R']);
    }
    return p;
  }

  /** Prepares an exercise's motion for sampling. */
  function compile(motion) {
    const keys = motion.keys.map(k => ({ t: k.t, pose: expand(Object.assign({}, motion.base, k)) }));
    const flags = { autoFingers: motion.base.fingers === undefined, pinned: motion.base.pin !== undefined };
    FLAGS.forEach(f => { flags[f] = motion.base[f]; });
    return { keys, flags, duration: motion.duration, alternate: !!motion.alternate, swap: motion.swap || 0 };
  }

  /** The same motion done wrong, for "common mistakes". change (data/mistakes.json):
      base: replaces base fields; all: fields set in every key; deep: fields set where the effort is highest;
      at: { keyIndex: fields }; duration, yaw: speed and best side to look from. */
  function spoil(motion, change) {
    const top = Math.max(...motion.keys.map(k => k.effort || 0));
    return Object.assign({}, motion, {
      duration: change.duration || motion.duration, camera: { yaw: change.yaw === undefined ? motion.camera.yaw : change.yaw },
      base: Object.assign({}, motion.base, change.base),
      keys: motion.keys.map((k, i) => Object.assign({}, k, change.all, k.effort === top ? change.deep : null, change.at && change.at[i]))
    });
  }

  // Monotone cubic so the body eases into holds and never overshoots a contact.
  function curve(y0, y1, y2, y3, x0, x1, x2, x3, t) {
    const h = x2 - x1, d1 = (y2 - y1) / h, d0 = x1 > x0 ? (y1 - y0) / (x1 - x0) : 0, d2 = x3 > x2 ? (y3 - y2) / (x3 - x2) : 0;
    const m1 = d0 * d1 <= 0 ? 0 : 2 * d0 * d1 / (d0 + d1), m2 = d1 * d2 <= 0 ? 0 : 2 * d1 * d2 / (d1 + d2);
    const t2 = t * t, t3 = t2 * t;
    return (2 * t3 - 3 * t2 + 1) * y1 + (t3 - 2 * t2 + t) * h * m1 + (3 * t2 - 2 * t3) * y2 + (t3 - t2) * h * m2;
  }

  /** Pose at phase 0..1 of the (looping) repetition. */
  function sample(clip, phase) {
    const K = clip.keys, n = K.length;
    phase -= Math.floor(phase);
    let i = n - 1;
    for (let k = 0; k < n; k++) if (K[k].t <= phase) i = k;
    if (phase < K[0].t) { i = n - 1; phase += 1; }
    const at = j => K[((j % n) + n) % n], tm = j => at(j).t + Math.floor(j / n);
    const x0 = tm(i - 1), x1 = tm(i), x2 = tm(i + 1), x3 = tm(i + 2);
    const a = at(i - 1).pose, b = at(i).pose, c = at(i + 1).pose, d = at(i + 2).pose;
    const t = x2 > x1 ? Math.min(1, (phase - x1) / (x2 - x1)) : 0, out = {};
    for (const k in b) {
      out[k] = Array.isArray(b[k])
        ? b[k].map((_, j) => curve(a[k][j], b[k][j], c[k][j], d[k][j], x0, x1, x2, x3, t))
        : curve(a[k], b[k], c[k], d[k], x0, x1, x2, x3, t);
    }
    return out;
  }

  /** Swaps left and right, used for exercises that alternate legs. */
  function flip(p) {
    const o = Object.assign({}, p, { pelvis: mirror('pelvis', p.pelvis), yaw: -p.yaw, roll: -p.roll, twist: -p.twist, lean: -p.lean });
    for (const k in SIDED) { o[k + 'L'] = mirror(k, p[k + 'R']); o[k + 'R'] = mirror(k, p[k + 'L']); }
    return o;
  }

  function blend(a, b, t) {
    const o = {};
    for (const k in a) o[k] = Array.isArray(a[k]) ? a[k].map((v, i) => v + (b[k][i] - v) * t) : a[k] + (b[k] - a[k]) * t;
    return o;
  }

  function twoBone(from, to, l1, l2, pole) {
    let v = sub(to, from), d = len(v);
    const dir = norm(v), max = (l1 + l2) * 0.9995, over = Math.max(0, d - max);
    d = Math.max(Math.abs(l1 - l2) + 0.01, Math.min(max, d));
    const c = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), side = perp(pole, dir);
    const mid = add(from, add(mul(dir, l1 * c), mul(side, l1 * Math.sqrt(Math.max(0, 1 - c * c)))));
    return { mid, end: add(from, mul(dir, d)), over };
  }

  function createSolver(bones) {
    const id = {}; bones.forEach((b, i) => { id[b.name] = i; });
    const R = n => bones[id[n]].pos;
    const count = bones.length, q = new Array(count), pos = new Array(count);
    const L = {
      uarm: len(sub(R('L_farm0'), R('L_uarm0'))), farm: len(sub(R('L_hand'), R('L_farm0'))),
      thigh: len(sub(R('L_shin'), R('L_thigh'))), shin: len(sub(R('L_foot'), R('L_shin')))
    };
    const put = (n, quat, p) => { q[id[n]] = quat; pos[id[n]] = p; };
    // Where a joint lands when it hangs off an already solved parent.
    const child = (parent, n) => add(pos[id[parent]], qrot(q[id[parent]], sub(R(n), R(parent))));

    function torso(p, base) {
      const Qp = qeuler(p.pitch, p.yaw, p.roll);
      const half = qeuler(p.spine / 2, p.twist / 2, p.lean / 2);
      const Qs = qmul(Qp, half), Qc = qmul(Qs, half);
      put('pelvis', Qp, base);
      put('spine', Qs, child('pelvis', 'spine'));
      put('chest', Qc, child('spine', 'chest'));
    }

    function arm(p, side, flags, info) {
      const s = side === 'L' ? 1 : -1, N = n => side + '_' + n;
      const rd = norm(sub(R(N('farm0')), R(N('uarm0')))), rb = [0, 0, 1], rp = [-s * 0.643, -0.766, 0];
      const Qc = q[id.chest];
      let space = [0, 0, 0, 1], origin = [0, 0, 0];
      if (flags.handSpace === 'head') { space = q[id.head]; origin = add(pos[id.head], qrot(space, sub([0, 1.70, 0], R('head')))); }
      const S0 = child('chest', N('clav')), rel = add(S0, qrot(Qc, sub(R(N('uarm0')), R(N('clav')))));
      if (flags.handSpace === 'chest') { space = Qc; origin = add(pos[id.chest], qrot(Qc, sub([0, R('L_uarm0')[1], R('L_uarm0')[2]], R('chest')))); }
      const fk = flags.armMode === 'fk';
      const goal = add(origin, qrot(space, p['hand' + side]));
      const reach = qrot(qconj(Qc), fk ? norm(p['aim' + side]) : norm(sub(goal, rel)));
      const lift = Math.max(0, reach[1] + 0.35) * 19 + p.shrug;
      put(N('clav'), qmul(Qc, qmul(qaxis(Z, s * lift), qaxis(Y, -s * Math.max(-0.3, reach[2]) * 11))), S0);
      const S = child(N('clav'), N('uarm0'));
      let E, W;
      if (fk) {
        const du = norm(p['aim' + side]), b = perp(p['bend' + side], du), f = p['flex' + side] * RAD;
        E = add(S, mul(du, L.uarm));
        W = add(E, add(mul(du, L.farm * Math.cos(f)), mul(b, L.farm * Math.sin(f))));
      } else {
        const r = twoBone(S, goal, L.uarm, L.farm, qrot(space, p['elbow' + side]));
        E = r.mid; W = r.end; info.reach = Math.max(info.reach, r.over);
      }
      const du = norm(sub(E, S)), df = norm(sub(W, E));
      let axis = cross(du, df);
      if (len(axis) < 0.02) axis = cross(du, mul(perp(p['elbow' + side], du), -1));
      axis = norm(axis);
      const bu = cross(axis, du), bf = cross(axis, df);
      const Qu = qframe(rd, rb, du, bu), Qf = qframe(rd, rb, df, bf);
      const Qcl = q[id[N('clav')]];
      put(N('uarm0'), qmul(Qcl, qswing(rd, qrot(qconj(Qcl), du))), S);
      put(N('uarm1'), Qu, S);
      const fingers = flags.autoFingers ? df : norm(qrot(space, p['fingers' + side]));
      const palm = perp(flags.palmMode === 'bend' ? bf : qrot(space, p['palm' + side]), fingers);
      const Qh = qframe(rd, rp, fingers, palm);
      // Forearm twist follows the thumb side of the hand.
      const thumb = perp(qrot(Qh, rb), df);
      put(N('farm0'), qnlerp(Qf, qframe(rd, rb, df, thumb), 0.25), E);
      put(N('farm1'), qframe(rd, rb, df, thumb), E);
      put(N('hand'), Qh, W);
      const curlAxis = [0, 0, -s], c = p['curl' + side];
      const Q1 = qmul(Qh, qaxis(curlAxis, c)), K = child(N('hand'), N('fing1'));
      put(N('fing1'), Q1, K);
      put(N('fing2'), qmul(Q1, qaxis(curlAxis, c * 1.05)), child(N('fing1'), N('fing2')));
      return { pos: add(W, qrot(Qh, add(mul(rd, 0.088), mul(rp, 0.031)))), axis: qrot(Qh, rb) };
    }

    function leg(p, side, info, flags) {
      const N = n => side + '_' + n;
      const Hp = child('pelvis', N('thigh'));
      if (flags.legMode === 'fk') return freeLeg(p, side, N, Hp);
      const yaw = qaxis(Y, p['footYaw' + side]), Qf = qmul(yaw, qaxis(X, p['footPitch' + side]));
      const ball = add(p['foot' + side], [0, R(N('toe'))[1], 0]);
      const ankle = add(ball, qrot(Qf, sub(R(N('foot')), R(N('toe')))));
      const r = twoBone(Hp, ankle, L.thigh, L.shin, p['knee' + side]);
      info.reach = Math.max(info.reach, r.over);
      const rt = norm(sub(R(N('shin')), R(N('thigh')))), rs = norm(sub(R(N('foot')), R(N('shin'))));
      const dt = norm(sub(r.mid, Hp)), ds = norm(sub(r.end, r.mid));
      const fwd = perp(p['knee' + side], norm(sub(r.end, Hp)));
      put(N('thigh'), qframe(rt, perp(Z, rt), dt, perp(fwd, dt)), Hp);
      put(N('shin'), qframe(rs, perp(Z, rs), ds, perp(fwd, ds)), r.mid);
      put(N('foot'), Qf, r.end);
      put(N('toe'), yaw, child(N('foot'), N('toe')));
    }

    // Legs driven by angles: thigh direction, knee bend and pointed toes.
    function freeLeg(p, side, N, Hp) {
      const rt = norm(sub(R(N('shin')), R(N('thigh')))), rs = norm(sub(R(N('foot')), R(N('shin'))));
      const dt = norm(p['legAim' + side]), f = p['legFlex' + side] * RAD, kf = perp(p['knee' + side], dt);
      const ds = norm(add(mul(dt, Math.cos(f)), mul(kf, -Math.sin(f)))), sf = norm(add(mul(kf, Math.cos(f)), mul(dt, Math.sin(f))));
      const K = add(Hp, mul(dt, L.thigh)), A = add(K, mul(ds, L.shin));
      const Qs = qframe(rs, perp(Z, rs), ds, sf), Qf = qmul(Qs, qaxis(X, p['ankle' + side]));
      put(N('thigh'), qframe(rt, perp(Z, rt), dt, kf), Hp);
      put(N('shin'), Qs, K);
      put(N('foot'), Qf, A);
      put(N('toe'), Qf, child(N('foot'), N('toe')));
    }

    /** Returns { q, pos, grips, reach }; reach > 0 means a target was too far away. */
    return function solve(p, flags) {
      const info = { reach: 0 };
      torso(p, p.pelvis);
      if (flags.pinned) {
        // Keep the shoulder blades on the floor while the hips move.
        const mid = add(pos[id.chest], qrot(q[id.chest], sub([0, R('L_uarm0')[1], R('L_uarm0')[2]], R('chest'))));
        torso(p, [0, p.pelvis[1] + p.pin[0] - mid[1], p.pelvis[2] + p.pin[1] - mid[2]]);
      }
      const Qh = qmul(qeuler(p.head, p.yaw, p.roll + p.lean), qaxis(Y, p.twist));
      put('neck', qnlerp(q[id.chest], Qh, 0.5), child('chest', 'neck'));
      put('head', Qh, child('neck', 'head'));
      const gl = arm(p, 'L', flags, info), gr = arm(p, 'R', flags, info);
      leg(p, 'L', info, flags); leg(p, 'R', info, flags);
      return { q, pos, grips: [gl, gr], reach: info.reach };
    };
  }

  root.HR = root.HR || {};
  root.HR.pose = { compile, spoil, sample, flip, blend, createSolver, expand, vec: { add, sub, mul, dot, cross, norm, len, perp, qrot, qmul, qframe } };
})(typeof window !== 'undefined' ? window : this);
