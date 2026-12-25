// Original design: a round golden hamster with cream cheeks that really do fill up.
import { quad, face, moves, perch } from './_pets.js';
const FUR = '#e6a253', CREAM = '#fdeed8', { sin, cos, PI, abs, min, max } = Math;
export default {
  id: 'biscuit', name: 'Biscuit', line: 'Small and Round', stage: 1, kind: 'pet', rig: 'quad', size: 1.35, accent: '#f08a3c', power: 'Cheek Stuffer', voice: { pitch: 900, bend: 1.6, wave: 'triangle' }, shadow: 0.70,
  build(k) {
    const p = quad(k, { fur: FUR, leg: '#f3b9a0', belly: CREAM, H: [0.53, 0.45, 0.45], B: [0.47, 0.43, 0.48], y: 0.54, headAt: [0, 0.30, 0.27], stance: [0.22, 0.27, -0.24], r: 0.085, len: 0.27 });
    p.head.add(k.ball(CREAM, [0.40, 0.25, 0.26], { at: [0, -0.16, 0.235] }));
    face(k, p, { r: 0.092, tall: 1.18, yaw: 0.52, pitch: 0.10, nose: '#e77f8c', y: -0.10, blush: null, muzzle: CREAM, wide: 0.075 });
    const cheek = s => { const j = k.joint([s * 0.27, -0.17, 0.22]); j.add(k.ball(CREAM, [0.19, 0.17, 0.18]), k.ball('#f9bfa6', [0.065, 0.045, 0.03], { at: [s * 0.08, 0.04, 0.155], rot: [0, s * 0.5, 0] })); p.head.add(j); return j; };
    const ear = s => { const j = k.joint([s * 0.32, 0.31, -0.02], [0, 0, -s * 0.55]); j.add(k.ball(FUR, [0.13, 0.14, 0.07], { at: [0, 0.06, 0] }), k.ball('#f3a7a0', [0.08, 0.09, 0.05], { at: [0, 0.06, 0.04] })); p.head.add(j); return j; };
    const tail = k.joint([0, -0.06, -0.46]); tail.add(k.ball('#f3b9a0', [0.07, 0.07, 0.09])); p.body.add(tail);
    const cl = cheek(1), cr = cheek(-1); return { ...p, earL: ear(1), earR: ear(-1), tail: [tail], cheekL: cl, cheekR: cr, extra: [cl, cr] };
  },
  clips: {
    ...moves,
    // Nibble, nibble, pause, look.
    idle(r, { u, t }, m) { const a = u * m.TAU, n = (m.span(u, 0.10, 0.16) * (1 - m.span(u, 0.55, 0.62))), c = sin(u * m.TAU * 12) * n; m.squash(r, 1 + sin(a) * 0.016 + c * 0.006); m.rot(r.head, c * 0.03, sin(a) * 0.14); for (const [j, s] of [[r.cheekL, 1], [r.cheekR, -1]]) j.scale.setScalar(1 + n * 0.10 + c * s * 0.07); m.rot(r.tail[0], 0, sin(a * 3) * 0.3); if (t % 2.6 < 0.12) m.face(r, 'shut'); },
    // Tiny legs going twice as fast as the rest of it.
    walk(r, { u }, m) { const a = u * m.TAU * 2, s = sin(a); m.legs(r, a, 0.75); m.mv(r.body, 0, abs(s) * 0.035); m.rot(r.body, 0.02, s * 0.05, s * 0.07); m.rot(r.head, 0, -s * 0.04, -s * 0.05); },
    run(r, { u }, m) { const a = u * m.TAU * 2, s = sin(a); m.legs(r, a, 1.15); m.mv(r.body, 0, 0.02 + abs(s) * 0.07); m.rot(r.body, 0.10, 0, s * 0.05); m.squash(r, 0.95 + abs(s) * 0.05); m.rot(r.head, -0.10); m.rot(r.earL, -0.5); m.rot(r.earR, -0.5); },
    // Runs in place on an unseen wheel.
    load(r, { u }, m) { const a = u * m.TAU * 4; m.legs(r, a, 1.1); m.mv(r.body, 0, abs(sin(a)) * 0.05); m.rot(r.body, 0.06, 0, sin(a) * 0.05); m.rot(r.head, -0.08, sin(u * m.TAU) * 0.15); },
    sleep(r, { u }, m) { const b = sin(u * m.TAU); r.settle(2.0); m.squash(r, 0.90 + b * 0.05); m.rot(r.head, 0.42); m.mv(r.head, 0, -0.10, -0.06); m.face(r, 'shut'); },
    special(r, { u }, m) { const s = m.span(u, 0, 0.10) * (1 - m.span(u, 0.90, 1)), c = sin(u * m.TAU * 11), full = [0.16, 0.28, 0.40, 0.52].reduce((n, t) => n + m.back(m.clamp((u - t) / 0.07)) * 0.21, 0) * (1 - m.span(u, 0.78, 0.84)), pop = m.bump(u, 0.77, 0.95); perch(r, m, s * 0.8); const g = u > 0.14 && u < 0.62 ? 1 : 0; m.rot(r.legFL, -s * 1.5 + c * 0.10 * g, 0, -s * 0.30); m.rot(r.legFR, -s * 1.5 - c * 0.10 * g, 0, s * 0.30); m.rot(r.head, -0.10 * s + c * 0.03 * g - pop * 0.25);
      for (const j of [r.cheekL, r.cheekR]) { j.scale.setScalar(1 + full); m.mv(j, (j === r.cheekL ? 1 : -1) * full * 0.10); } m.squash(r, 1 - full * 0.05 + pop * 0.16); m.face(r, u > 0.60 && u < 0.78 ? 'shut' : u > 0.78 ? 'happy' : 'open'); },
  },
  fx: { special(f, { u, at }, c, r) { const [x, y, z] = at(r.mouth), Y = y - z * 0.376 + 0.35, seed = (a, b, s, q, d) => { f.put('drop', '#4a3a34', a, b, d, s, { rot: q }); f.put('drop', '#f3e3c3', a, b, d, s * 0.45, { rot: q }); };
    [0.16, 0.28, 0.40, 0.52].forEach((t, i) => { const k = (u - t + 0.13) / 0.13; if (k > 0 && k < 1) { const s = i % 2 ? -1 : 1, X = s * 1.25 * (1 - k); seed(x + X, Y + 0.5 * (1 - k) + sin(PI * k) * 0.45, 0.13, k * 7, 1.4); } });
    if (u > 0.78) { const k = min(1, (u - 0.78) / 0.2); for (let i = 0; i < 8; i++) { const a = PI * (0.08 + i * 0.12); seed(cos(a) * (0.4 + k * 1.0), 0.9 + sin(a) * k * 1.4 - k * k * 0.7, 0.12 * (1 - k * k), k * 5 + i, -1); } } } },
};
