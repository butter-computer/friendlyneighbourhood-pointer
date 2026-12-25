// Original design: a pompom of a duckling with one tuft of hair and feet too big for it.
const YEL = '#ffd14a', DEEP = '#f5b52e', ORG = '#f58a35', { sin, cos, PI, abs, max, min } = Math;
export default {
  id: 'puddle', name: 'Puddle', line: 'Little Birds', stage: 1, kind: 'pet', rig: 'biped', size: 1.35, accent: '#4bb3ea', power: 'Puddle Stomp', voice: { pitch: 820, bend: 1.3, wave: 'square' }, shadow: 0.62,
  build(k) {
    const body = k.joint([0, 0.50, 0]), H = [0.46, 0.42, 0.42]; body.add(k.ball(YEL, [0.42, 0.36, 0.45]), k.ball('#ffe48f', [0.30, 0.26, 0.24], { at: [0, -0.04, 0.24] }));
    const head = k.joint([0, 0.50, 0.12]); body.add(head); head.add(k.ball(YEL, H)); for (const s of [-1, 1]) head.add(k.eye({ head: H, yaw: s * 0.58, pitch: 0.08, r: 0.085, tall: 1.3, iris: '#2a2430' }), k.ball('#ffae6b', [0.07, 0.042, 0.03], { at: [s * 0.33, -0.10, 0.28], rot: [0, s * 0.85, 0] }));
    const beak = k.joint([0, -0.06, 0.38]); beak.add(k.ball(ORG, [0.145, 0.052, 0.15], { at: [0, 0.01, 0.05] })); const jaw = k.joint([0, -0.085, 0.38]); jaw.add(k.ball('#dd6f22', [0.115, 0.038, 0.12], { at: [0, -0.005, 0.03] })); head.add(beak, jaw);
    const tuft = k.chain(DEEP, [0.055, 0.048, 0.04], 0.09, { at: [0, 0.38, -0.02] }); tuft[0].rotation.x = 1.7; tuft[1].rotation.x = -0.6; tuft[2].rotation.x = -0.7; head.add(tuft[0]);
    const wing = s => { const j = k.joint([s * 0.38, 0.08, -0.02], [0, 0, s * 0.35]); j.add(k.ball(DEEP, [0.085, 0.20, 0.20], { at: [s * 0.02, -0.15, -0.04] })); body.add(j); return j; };
    const leg = s => { const j = k.joint([s * 0.17, -0.26, 0.02]); j.add(k.limb(ORG, 0.055, 0.05, 0.15), k.ball(ORG, [0.135, 0.045, 0.18], { at: [0, -0.20, 0.07] })); body.add(j); return j; };
    const tail = k.joint([0, 0.10, -0.38], [0.9, 0, 0]); tail.add(k.ball(DEEP, [0.13, 0.08, 0.17], { at: [0, 0, -0.07] })); body.add(tail);
    return { body, head, jaw, armL: wing(1), armR: wing(-1), legL: leg(1), legR: leg(-1), legLen: 0.22, tail: [tail], tuft, extra: tuft, mid: 0.66 };
  },
  clips: {
    idle(r, p, m, base) { base(); const { u } = p, a = u * m.TAU, w = sin(u * m.TAU * 7) * m.bump(u, 0.32, 0.52); m.rot(r.tail[0], 0, w * 0.9); m.rot(r.body, 0, w * 0.06, sin(a) * 0.03); m.wave(r.tuft, a, 0.12, 'x'); const f = m.bump(u, 0.66, 0.80); m.rot(r.armL, 0, 0, f * 0.6); m.rot(r.armR, 0, 0, -f * 0.6); },
    walk(r, { u }, m) { const a = u * m.TAU, s = sin(a); m.legs(r, a, 0.85); m.rot(r.armL, s * 0.68); m.rot(r.armR, -s * 0.68); m.mv(r.body, s * 0.05, abs(cos(a)) * 0.07); m.rot(r.body, 0.04, s * 0.13, -s * 0.18); m.rot(r.head, 0, -s * 0.08, s * 0.14); m.rot(r.tail[0], 0, s * 0.5); m.wave(r.tuft, a, 0.2, 'x'); },
    // Flat-out flapping and still not flying.
    run(r, { u }, m) { const a = u * m.TAU, f = 1.15 + sin(a * 2) * 0.6; m.legs(r, a, 1.2); m.mv(r.body, 0, 0.04 + abs(sin(a)) * 0.14); m.rot(r.body, 0.30, 0, sin(a) * 0.08); m.rot(r.head, -0.24); r.armL.rotation.set(0.3, 0, f); r.armR.rotation.set(0.3, 0, -f); m.wave(r.tuft, a, 0.22, 'x'); },
    volume(r, { u }, m) { const h = m.bump(u, 0.02, 1) ** 0.6, q = max(0, sin(u * m.TAU * 2.5)); m.rot(r.head, -h * 0.28); m.rot(r.jaw, h * q * 0.75); m.squash(r, 1 + h * q * 0.08); m.rot(r.armL, 0, 0, h * q * 1.0); m.rot(r.armR, 0, 0, -h * q * 1.0); m.face(r, 'happy'); },
    sleep(r, { u }, m) { const b = sin(u * m.TAU); r.settle(1); m.squash(r, 0.92 + b * 0.04); m.mv(r.head, 0, -0.15, -0.02); m.rot(r.head, 0.30, 0.35, 0.12); m.face(r, 'shut'); },
    special(r, { u }, m) { for (const [t, h] of [[0.02, 0.30], [0.24, 0.42], [0.46, 0.78]]) { const k = m.clamp((u - t) / (h > 0.7 ? 0.28 : 0.20)), up = sin(PI * k), e = t + (h > 0.7 ? 0.28 : 0.20), l = m.bump(u, e - 0.01, e + 0.13); m.mv(r.root, 0, up * h); m.squash(r, 1 + up * 0.08 - l * 0.24); m.rot(r.armL, 0, 0, up * (1.1 + sin(u * 60) * 0.35)); m.rot(r.armR, 0, 0, -up * (1.1 + sin(u * 60) * 0.35)); m.rot(r.legL, -up * 0.5, 0, up * 0.25); m.rot(r.legR, -up * 0.5, 0, -up * 0.25); m.rot(r.jaw, up * 0.5); } m.wave(r.tuft, u * 30, 0.2, 'x'); m.face(r, 'happy'); },
  },
  fx: { special(f, { u }) { for (const [t, n, s] of [[0.22, 6, 0.7], [0.44, 8, 0.9], [0.74, 12, 1.35]]) { const k = (u - t) / 0.26; if (k <= 0 || k >= 1) continue; f.put('dot', '#8fd4f7', 0, -0.34, -1, (0.5 + k * 0.6) * s, { sy: 0.34, alpha: 1 - k }); for (let i = 0; i < n; i++) { const a = PI * (i + 0.5) / n; f.put('drop', i % 2 ? '#4bb3ea' : '#8fd4f7', cos(a) * (0.4 + k * 0.9 * s), (i % 2 ? 0.05 : -0.30) + sin(a) * k * 1.7 * s - k * k * 1.2 * s, i % 2 ? 1 : -1, 0.11 * s * (1 - k * 0.6), { rot: a - PI / 2 + (cos(a) > 0 ? -1 : 1) * k * 1.8 }); } } } },
};
