// Shared body and moves for the small four-legged pets. Each pet adds its own ears, tail, colours and special.
const { sin, cos, PI, abs, max } = Math;
export const INK = '#2a2430';
export function quad(k, o) {
  const { fur, leg = fur, H = [0.54, 0.45, 0.45], B = [0.38, 0.35, 0.50], y = 0.56, headAt = [0, 0.38, 0.34], stance = [0.21, 0.25, -0.27], r = 0.115, len = 0.245 } = o;
  const body = k.joint([0, y, 0]); body.add(k.ball(fur, B)); if (o.belly) body.add(k.ball(o.belly, [B[0] * 0.80, B[1] * 0.86, B[2] * 0.62], { at: [0, -0.06, B[2] * 0.44] }));
  const head = k.joint(headAt); body.add(head); head.add(k.ball(fur, H));
  const L = (x, z) => { const j = k.joint([x, 0.36 - y, z]); j.add(k.limb(leg, r, r * 1.04, len)); body.add(j); return j; };
  const [sx, zf, zb] = stance;
  return { body, head, H, legFL: L(sx, zf), legFR: L(-sx, zf), legBL: L(sx, zb), legBR: L(-sx, zb), mid: 0.70 };
}
// Eyes, nose and a small "w" mouth. The open mouth stays hidden until the pet calls out.
export function face(k, p, o = {}) {
  const [a, b, c] = p.H, { nose = '#e88a9c', line = INK, y = -0.13, muzzle, wide = 0.10, blush } = o, h = p.head;
  for (const s of [-1, 1]) h.add(k.eye({ head: p.H, yaw: s * (o.yaw ?? 0.50), pitch: o.pitch ?? 0.0, r: o.r ?? 0.095, tall: o.tall ?? 1.25, white: o.white, iris: o.iris ?? INK, lid: o.lid, pupil: 0.77 }));
  const z = c * Math.sqrt(max(0.1, 1 - (y / b) ** 2)); if (muzzle) for (const s of [-1, 1]) h.add(k.ball(muzzle, [wide * 1.25, 0.10, 0.10], { at: [s * wide * 0.72, y - 0.045, z - 0.03] }));
  const f = z + (muzzle ? 0.055 : 0.012); h.add(k.ball(nose, [0.052, 0.036, 0.04], { at: [0, y + 0.025, f] }));
  for (const s of [-1, 1]) h.add(k.tube(line, [[0, y - 0.01, f + 0.012], [s * 0.012, y - 0.055, f + 0.008], [s * 0.05, y - 0.078, f - 0.004], [s * 0.095, y - 0.052, f - 0.022]], 0.0125));
  const mouth = k.joint([0, y - 0.09, f - 0.02]); mouth.add(k.ball('#7a2f45', [0.075, 0.075, 0.045]), k.ball('#f0899b', [0.048, 0.036, 0.03], { at: [0, -0.03, 0.028] })); mouth.scale.setScalar(0.01); h.add(mouth); p.mouth = mouth;
  if (blush) for (const s of [-1, 1]) { const w = s * 0.86, v = -0.24; h.add(k.ball(blush, [0.075, 0.045, 0.03], { at: [sin(w) * cos(v) * a * 0.97, sin(v) * b, cos(w) * cos(v) * c * 0.97], rot: [0, w, 0] })); }
  return p;
}
const open = (r, k) => r.mouth?.scale.setScalar(max(0.01, k));
// Sits up like a real pet: hips down, chest up, front legs straight.
export const perch = (r, m, a = 1) => { m.rot(r.body, -0.52 * a); m.mv(r.body, 0, -0.10 * a, -0.04 * a); m.rot(r.head, 0.50 * a); for (const l of [r.legFL, r.legFR]) m.rot(l, 0.50 * a); m.rot(r.legBL, -0.95 * a, 0, 0.30 * a); m.rot(r.legBR, -0.95 * a, 0, -0.30 * a); };
export const call = open;
export const moves = {
  walk(r, { u }, m) { const a = u * m.TAU, s = sin(a); m.legs(r, a, 0.58); m.mv(r.body, s * 0.025, abs(cos(a)) * 0.05); m.rot(r.body, 0.02, s * 0.09, s * 0.06); m.rot(r.head, sin(a * 2) * 0.04, -s * 0.07, -s * 0.05); m.wave(r.tail, a, 0.20); m.rot(r.earL, sin(a * 2 - 1) * 0.12); m.rot(r.earR, sin(a * 2 - 1) * 0.12); },
  // A gallop: the back coils and opens, front and back legs in pairs.
  run(r, { u }, m) { const a = u * m.TAU, g = sin(a), up = max(0, cos(a)); m.mv(r.body, 0, up * 0.20); m.rot(r.body, 0.04 + g * 0.20); r.body.scale.z *= 1 + g * -0.09; r.body.scale.y *= 1 + g * 0.05; m.rot(r.head, -0.05 - g * 0.17); m.rot(r.legFL, g * 1.05 - 0.15); m.rot(r.legFR, sin(a + 0.45) * 1.05 - 0.15); m.rot(r.legBL, -g * 1.1 + 0.15); m.rot(r.legBR, -sin(a + 0.45) * 1.1 + 0.15); m.rot(r.earL, -0.4 - g * 0.15); m.rot(r.earR, -0.4 - g * 0.15); r.tail?.forEach((j, i) => m.rot(j, (i ? 0.02 : -0.45) + sin(a - i * 0.6) * 0.16)); },
  // Sits up, then washes one paw.
  sit(r, { u }, m) { const b = sin(u * m.TAU), w = m.span(u, 0.36, 0.46) * (1 - m.span(u, 0.86, 0.96)), l = sin(u * m.TAU * 7) * w; perch(r, m); m.squash(r, 1 + b * 0.012); m.rot(r.head, w * 0.20 + l * 0.09, b * 0.12 * (1 - w) - w * 0.32, w * 0.14); m.rot(r.legFR, -w * 1.75 + l * 0.10, 0, w * 0.35); m.wave(r.tail, u * m.TAU, 0.22); if (w > 0.6) m.face(r, 'shut'); },
  left(r, { u }, m) { bat(r, u, 1, m); }, right(r, { u }, m) { bat(r, u, -1, m); },
  volume(r, { u }, m) { const h = m.bump(u, 0.02, 1) ** 0.6; m.rot(r.head, -h * 0.30, 0, sin(u * 40) * 0.02 * h); m.rot(r.body, -h * 0.08); m.squash(r, 1 + h * 0.05); open(r, h * 1.15); m.face(r, 'happy'); m.wave(r.tail, u * m.TAU * 2, 0.22); },
};
function bat(r, u, s, m) { const w = m.span(u, 0, 0.22) * (1 - m.span(u, 0.24, 0.38)), h = m.span(u, 0.24, 0.40) * (1 - m.span(u, 0.62, 1)), L = s > 0 ? r.legFL : r.legFR; m.rot(L, -w * 1.9 - h * 1.15, 0, s * w * 0.35); m.rot(r.body, h * 0.12 - w * 0.16, -s * h * 0.12, s * (w * 0.10 - h * 0.05)); m.mv(r.body, 0, 0, h * 0.07 - w * 0.03); m.rot(r.head, h * 0.10 - w * 0.05, s * (h * 0.14), -s * w * 0.12); m.rot(r.tail?.[0], 0, s * (w - h) * 0.4); m.squash(r, 1 + w * 0.04 - h * 0.05); }
// Cats.
export const cat = {
  ...moves,
  idle(r, { u, t }, m) { const a = u * m.TAU, b = sin(a), tw = m.bump(u, 0.60, 0.66) + m.bump(u, 0.70, 0.76); m.squash(r, 1 + b * 0.018); m.rot(r.head, b * 0.025, sin(a - 0.5) * 0.12, sin(a) * 0.03); r.tail.forEach((j, i) => m.rot(j, 0, sin(a - i * 0.55) * 0.17, 0)); m.rot(r.earL, 0, 0, -tw * 0.35); if (t % 2.9 < 0.14) m.face(r, 'shut'); },
  // Curled up in a ring with the tail round the front.
  sleep(r, { u }, m) { const b = sin(u * m.TAU); r.settle(1.95); m.squash(r, 0.93 + b * 0.03); m.rot(r.body, 0, 0, 0.06); m.rot(r.head, 0.30, -0.22, 0.14); m.mv(r.head, 0, -0.13, 0); r.collar?.scale.setScalar(0.01); r.tail.forEach((j, i) => j.rotation.set(i ? 0 : -0.12, i ? 2.2 / r.tail.length : 0.75, 0)); m.rot(r.earL, 0, 0, -0.15); m.rot(r.earR, 0, 0, 0.15); m.face(r, 'shut'); },
};
// A collar with a bell. It hides under the chin while the pet sleeps.
export function collar(k, p, color, r = 0.37, at = [0, 0.10, 0.20]) { const j = k.joint([0, 0, 0]), b = r * 0.73; j.add(k.ring(color, r, 0.05, { at, rot: [-0.62, 0, 0] }), k.ball('#ffc93c', [0.085, 0.085, 0.085], { at: [0, at[1] - b, at[2] + 0.29] }), k.ball('#8a5a10', [0.022, 0.034, 0.02], { at: [0, at[1] - b - 0.02, at[2] + 0.37] })); p.body.add(j); return j; }
export const triEar = (k, p, fur, inner, o = {}) => s => { const { at = [0.31, 0.27, 0.0], lean = 0.30, w = 0.20, h = 0.36 } = o, j = k.joint([s * at[0], at[1], at[2]], [0.05, 0, -s * lean]); j.add(k.lathe(fur, [[w, -0.04], [w * 0.92, h * 0.12], [w * 0.58, h * 0.50], [w * 0.26, h * 0.82], [w * 0.13, h * 0.92], [0, h * 0.95]], { scale: [1, 1, 0.55] }), k.cone(inner, w * 0.60, h * 0.68, { scale: [1, 1, 0.35], at: [0, 0.03, w * 0.42], rot: [-0.10, 0, 0] })); p.head.add(j); return j; };
