// Clips are pure functions of time, so any frame can be rendered on its own.
export const CLIPS = {
  idle: [3.2, 1], walk: [0.64, 1], run: [0.40, 1], sit: [3, 1], sleep: [3.6, 1], wake: [0.9, 0], load: [1.4, 1],
  left: [0.38, 0], right: [0.38, 0], both: [0.5, 0], drag: [0.8, 1], scroll: [0.6, 1], volume: [0.8, 0],
  gentle: [1.3, 0], dizzy: [1.9, 0], special: [2.2, 0],
  lie: [3.8, 1], stretch: [1.9, 0], look: [2.4, 0], roll: [1.9, 0], chase: [1.7, 0], hop: [0.62, 0], skid: [0.6, 0], carry: [0.7, 1],
};
const { sin, cos, PI, max, min, abs } = Math, TAU = PI * 2;
export const clamp = (x, a = 0, b = 1) => min(b, max(a, x));
export const ease = x => { x = clamp(x); return x * x * (3 - 2 * x); };
export const span = (u, a, b) => ease((u - a) / (b - a));       // 0 to 1 between a and b
export const bump = (u, a, b) => sin(PI * clamp((u - a) / (b - a))); // rises then falls
export const back = x => { x = clamp(x) - 1; return 1 + 2.7 * x * x * x + 1.7 * x * x; };
const rot = (j, x = 0, y = 0, z = 0) => { if (j) { j.rotation.x += x; j.rotation.y += y; j.rotation.z += z; } };
const mv = (j, x = 0, y = 0, z = 0) => { if (j) { j.position.x += x; j.position.y += y; j.position.z += z; } };
const squash = (r, k) => { r.body.scale.y *= k; r.body.scale.x *= 1 + (1 - k) * 0.55; r.body.scale.z *= 1 + (1 - k) * 0.55; };
const wave = (js, t, amp, axis = 'y', lag = 0.55) => js?.forEach((j, i) => { j.rotation[axis] += sin(t - i * lag) * amp; });
const legs = (r, a, amp) => {
  if (r.kind === 'quad') { rot(r.legFL, sin(a) * amp); rot(r.legBR, sin(a + 0.35) * amp); rot(r.legFR, -sin(a) * amp); rot(r.legBL, -sin(a + 0.35) * amp); }
  else { rot(r.legL, sin(a) * amp); rot(r.legR, -sin(a) * amp); rot(r.armL, -sin(a) * amp * 0.8); rot(r.armR, sin(a) * amp * 0.8); }
};
const armL = r => r.armL ?? r.legFL, armR = r => r.armR ?? r.legFR;
const face = (r, mode) => r.eyes.forEach(e => { e.open.visible = mode === 'open'; e.happy.visible = mode === 'happy'; e.shut.visible = mode === 'shut'; });
export const base = {
  idle(r, { u, t }) {
    const b = sin(u * TAU); squash(r, 1 + b * 0.018); rot(r.head, b * 0.025, sin(u * TAU) * 0.10, 0); wave(r.tail, u * TAU, 0.16);
    rot(r.armL, 0, 0, b * 0.04); rot(r.armR, 0, 0, -b * 0.04); wave(r.wings, u * TAU * 2, 0.10, 'y', PI);
    if (t % 2.9 < 0.13) face(r, 'shut');
    const tw = bump(u, 0.62, 0.70); rot(r.earL, 0, 0, tw * 0.35);
  },
  walk(r, { u }) { const a = u * TAU; legs(r, a, 0.62); mv(r.body, 0, abs(sin(a)) * 0.07); rot(r.body, 0.05, 0, sin(a) * 0.05); rot(r.head, sin(a * 2) * 0.04, 0, -sin(a) * 0.05); wave(r.tail, a, 0.24); rot(r.earL, sin(a * 2) * 0.1); rot(r.earR, sin(a * 2) * 0.1); },
  run(r, { u }) { const a = u * TAU; legs(r, a, 1.05); mv(r.body, 0, abs(sin(a)) * 0.17); rot(r.body, 0.22 + sin(a * 2) * 0.05); rot(r.head, -0.16); wave(r.tail, a, 0.22, 'x'); rot(r.earL, -0.45); rot(r.earR, -0.45); wave(r.cape, a, 0.25, 'x'); },
  sit(r, { u }) { r.settle(1); const b = sin(u * TAU); rot(r.head, b * 0.03, sin(u * TAU) * 0.22); wave(r.tail, u * TAU, 0.22); squash(r, 1 + b * 0.015); },
  sleep(r, { u }) { r.settle(1.9); face(r, 'shut'); squash(r, 0.90 + sin(u * TAU) * 0.035); rot(r.head, 0.42, 0, 0.16); wave(r.tail, u * TAU, 0.05); rot(r.earL, 0, 0, -0.2); rot(r.earR, 0, 0, 0.2); },
  wake(r, { u }) { const k = 1 - span(u, 0.1, 0.6); r.settle(1.9 * k); face(r, u < 0.35 ? 'shut' : 'open'); const s = bump(u, 0.35, 0.95); squash(r, 1 + s * 0.16 - k * 0.08); rot(r.head, -s * 0.35 + k * 0.4); rot(armL(r), -s * 1.3); rot(armR(r), -s * 1.3); },
  load(r, { u }) { r.settle(0.8); rot(r.head, -0.08, sin(u * TAU) * 0.35, sin(u * TAU) * 0.1); wave(r.tail, u * TAU, 0.3); r.eyes.forEach(e => { e.look.position.x += cos(u * TAU) * e.r * 0.2; e.look.position.y += sin(u * TAU) * e.r * 0.2; }); },
  left(r, p) { tap(r, p.u, 1); }, right(r, p) { tap(r, p.u, -1); },
  both(r, { u }) { const w = bump(u, 0, 0.35), h = bump(u, 0.2, 1); squash(r, 1 - w * 0.12 + h * 0.08); mv(r.body, 0, h * 0.24); rot(armL(r), -h * 2.1); rot(armR(r), -h * 2.1); rot(r.head, -h * 0.15); face(r, 'happy'); },
  drag(r, { u }) { const a = u * TAU; rot(r.body, 0.14, 0, sin(a) * 0.06); rot(armL(r), -1.25 + sin(a) * 0.15); rot(armR(r), -1.25 - sin(a) * 0.15); rot(r.head, 0.12); wave(r.tail, a, 0.3); if (r.legL) { rot(r.legL, sin(a) * 0.5); rot(r.legR, -sin(a) * 0.5); } },
  scroll(r, { u }) { r.settle(0.7); r.spin.rotation.x += u * TAU; mv(r.root, 0, 0.12); face(r, 'happy'); },
  volume(r, { u }) { const h = bump(u, 0.05, 1); rot(r.head, -h * 0.42); squash(r, 1 + h * 0.09); if (r.jaw) rot(r.jaw, h * 0.6); if (r.mouth) r.mouth.scale.setScalar(1 + h * 1.4); face(r, 'happy'); wave(r.tail, u * TAU * 2, 0.2); },
  gentle(r, { u }) { const h = bump(u, 0, 1), a = sin(u * TAU * 2.5); face(r, 'happy'); rot(r.body, 0, 0, a * 0.13 * h); rot(r.head, 0, a * 0.2 * h, -a * 0.22 * h); wave(r.tail, u * TAU * 3, 0.4 * h); },
  dizzy(r, { u }) { const s = 1 - (1 - span(u, 0, 0.55)) ** 2, f = span(u, 0.5, 0.66) * (1 - span(u, 0.86, 1)); r.spin.rotation.y += s * TAU * 3; r.spin.rotation.z += f * 1.35; mv(r.root, 0, f * 0.18); rot(r.head, 0, 0, sin(u * TAU * 3) * 0.2); rot(armL(r), 0, 0, 0.9 * bump(u, 0, 0.6)); rot(armR(r), 0, 0, -0.9 * bump(u, 0, 0.6)); face(r, u > 0.45 && u < 0.92 ? 'shut' : 'open'); },
  special(r, { u }) { const w = bump(u, 0, 0.3), h = bump(u, 0.22, 0.95); squash(r, 1 - w * 0.16 + h * 0.10); mv(r.body, 0, h * 0.35); rot(armL(r), 0, 0, h * 1.5); rot(armR(r), 0, 0, -h * 1.5); rot(r.head, -h * 0.2); },
};
function tap(r, u, side) {
  const w = bump(u, 0, 0.3), h = u < 0.3 ? 0 : 1 - span(u, 0.55, 1), arm = side > 0 ? armL(r) : armR(r);
  rot(arm, w * 0.5 - h * 1.75, 0, side * h * 0.25); rot(r.body, h * 0.10 - w * 0.05, -side * h * 0.22, 0); squash(r, 1 - w * 0.06 + h * 0.04); rot(r.head, h * 0.08, side * h * 0.16);
}
// Moves every body can do. Quads use their legs, bipeds their arms, and the rest use the whole body.
Object.assign(base, {
  lie(r, { u, t }) { r.settle(1.9); const a = u * TAU; squash(r, 0.94 + sin(a) * 0.02); rot(r.head, 0.05 + sin(a) * 0.03, sin(a) * 0.26, sin(a * 2) * 0.04); wave(r.tail, a * 2, 0.26); if (t % 3.1 < 0.22) face(r, 'shut'); const tw = bump(u, 0.3, 0.38); rot(r.earR, 0, 0, -tw * 0.4); },
  stretch(r, { u }) { // reach forward and down, then arch up tall
    const d = span(u, 0, 0.22) * (1 - span(u, 0.42, 0.56)), up = span(u, 0.5, 0.64) * (1 - span(u, 0.86, 1)), q = sin(u * 90) * 0.008 * (d + up);
    face(r, d + up > 0.4 ? 'shut' : 'open');
    if (r.kind === 'quad') { rot(r.body, d * 0.34 - up * 0.10); mv(r.body, 0, -d * 0.10 + up * 0.05, -d * 0.12); rot(r.legFL, -d * 1.25); rot(r.legFR, -d * 1.25); rot(r.legBL, -d * 0.30 + up * 0.35); rot(r.legBR, -d * 0.30 + up * 0.35); rot(r.head, -d * 0.45 - up * 0.40); wave(r.tail, 0, 0); r.tail?.forEach(j => rot(j, -(d + up) * 0.22)); }
    else { rot(r.body, d * 0.30 - up * 0.12); rot(armL(r), -d * 1.2 - up * 2.6, 0, up * 0.35); rot(armR(r), -d * 1.2 - up * 2.6, 0, -up * 0.35); rot(r.head, d * 0.25 - up * 0.35); wave(r.wings, 0, 0); r.wings?.forEach?.((w, i) => rot(w, 0, 0, (i % 2 ? -1 : 1) * up * 0.35)); }
    squash(r, 1 - d * 0.10 + up * 0.17 + q);
  },
  look(r, { u }) { // left, right, then up at something
    const L = span(u, 0.04, 0.16) * (1 - span(u, 0.30, 0.42)), R = span(u, 0.32, 0.46) * (1 - span(u, 0.60, 0.70)), U = span(u, 0.66, 0.76) * (1 - span(u, 0.90, 1)), y = (L - R) * 0.75;
    rot(r.head, -U * 0.42, y, (R - L) * 0.12 + U * 0.20); rot(r.body, 0, y * 0.22, (L - R) * 0.05); squash(r, 1 + U * 0.07 + (L + R) * 0.02); rot(r.earL, 0, 0, (R + U) * -0.25); rot(r.earR, 0, 0, (L + U) * 0.25); wave(r.tail, u * TAU * 2, 0.16);
    r.eyes.forEach(e => { e.look.position.x += y * e.r * 0.35; e.look.position.y += U * e.r * 0.3; }); if ((u > 0.30 && u < 0.34) || (u > 0.62 && u < 0.66)) face(r, 'shut');
  },
  roll(r, { u }) { // flop on its side, all the way over its back, and up again
    const down = span(u, 0, 0.16) * (1 - span(u, 0.84, 1)), k = span(u, 0.14, 0.86), a = k * TAU, wig = bump(u, 0.36, 0.66), s = sin(u * TAU * 5) * wig; r.settle(1.2 * down);
    r.spin.rotation.z += -a; mv(r.root, 0, (sin(a / 2) ** 2) * max(-0.18, ((r.tall ?? 1.7) - r.mid * 2) * 0.92)); squash(r, 1 - down * 0.08); face(r, down > 0.5 ? 'happy' : 'open');
    if (r.kind === 'quad') for (const [l, d] of [[r.legFL, 1], [r.legFR, -1], [r.legBL, -1], [r.legBR, 1]]) rot(l, s * 0.6 * d); else { rot(armL(r), s * 0.5 - wig * 0.5); rot(armR(r), -s * 0.5 - wig * 0.5); } wave(r.tail, u * TAU * 4, 0.3 * wig); rot(r.head, 0, 0, s * 0.18);
  },
  chase(r, { u }) { // two quick laps after its own tail
    const k = span(u, 0.06, 0.88), go = bump(u, 0.04, 0.94), a = u * TAU * 6; legs(r, a, 0.8 * go); r.spin.rotation.y += k * TAU * 2; mv(r.body, 0, abs(sin(a)) * 0.08 * go); rot(r.body, 0, 0, go * 0.20); rot(r.head, 0.10 * go, go * 0.65, 0); r.tail?.forEach(j => rot(j, 0, go * 0.42)); if (u > 0.9) face(r, 'shut');
  },
  hop(r, { u }) { const w = bump(u, 0, 0.26), up = sin(PI * clamp((u - 0.18) / 0.58)), l = bump(u, 0.72, 1); squash(r, 1 - w * 0.22 + bump(u, 0.18, 0.5) * 0.18 - l * 0.18); mv(r.root, 0, up * 0.62); rot(r.body, -up * 0.10); face(r, up > 0.3 ? 'happy' : 'open'); if (r.kind === 'quad') { for (const j of [r.legFL, r.legFR]) rot(j, -up * 0.9); for (const j of [r.legBL, r.legBR]) rot(j, up * 0.9); } else { rot(armL(r), 0, 0, up * 1.5); rot(armR(r), 0, 0, -up * 1.5); } r.tail?.forEach(j => rot(j, -up * 0.2)); rot(r.earL, up * 0.4); rot(r.earR, up * 0.4); },
  skid(r, { u }) { // digs in and leans back, then rocks forward
    const s = 1 - span(u, 0.18, 0.62), f = bump(u, 0.45, 0.95); rot(r.body, -s * 0.34 + f * 0.12); mv(r.body, 0, -s * 0.05, -s * 0.06); squash(r, 1 - s * 0.10 + f * 0.05); rot(r.head, s * 0.30 - f * 0.08);
    if (r.kind === 'quad') { for (const j of [r.legFL, r.legFR]) rot(j, -s * 0.55); for (const j of [r.legBL, r.legBR]) rot(j, -s * 0.75); } else { rot(r.legL, -s * 0.7); rot(r.legR, -s * 0.5); rot(armL(r), -s * 0.6, 0, s * 0.8); rot(armR(r), -s * 0.6, 0, -s * 0.8); } wave(r.tail, 0, 0); rot(r.earL, s * 0.35); rot(r.earR, s * 0.35);
  },
  carry(r, { u, pace = 1 }) { // proud little steps with something held out in front or overhead
    const a = u * TAU, s = sin(a); legs(r, a, 0.5 * pace); mv(r.body, 0, abs(s) * 0.06 * pace); rot(r.body, -0.05, 0, s * 0.05 * pace); rot(r.head, -0.12, 0, -s * 0.04); wave(r.tail, a, 0.2); squash(r, 1 + cos(a * 2) * 0.015);
    if (r.kind === 'biped') { r.armL && (r.armL.rotation.x = -2.65 + s * 0.06); r.armR && (r.armR.rotation.x = -2.65 - s * 0.06); }
  },
});
export const tools = { rot, mv, squash, wave, legs, face, span, bump, ease, back, clamp, armL, armR, TAU };
