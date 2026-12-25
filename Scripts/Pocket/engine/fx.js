import * as THREE from 'three';
// Immediate-mode effects: call these every frame with positions computed from time. Nothing is stored.
const shapeGeo = pts => new THREE.ShapeGeometry(new THREE.Shape(pts.map(p => new THREE.Vector2(...p))));
const star = n => { const p = []; for (let i = 0; i < n * 2; i++) { const a = i / n * Math.PI + Math.PI / 2, r = i % 2 ? 0.36 : 1; p.push([Math.cos(a) * r, Math.sin(a) * r]); } return shapeGeo(p); };
const curveGeo = f => { const s = new THREE.Shape(); f(s); return new THREE.ShapeGeometry(s, 16); };
const GEO = {
  dot: new THREE.CircleGeometry(1, 28), star4: star(4), star5: star(5),
  halo: new THREE.RingGeometry(0.86, 1, 48), arc: new THREE.RingGeometry(0.80, 1, 24, 1, -0.7, 1.4),
  flame: curveGeo(s => { s.moveTo(0, 1.5); s.bezierCurveTo(0.35, 0.7, 0.8, 0.3, 0.62, -0.4); s.bezierCurveTo(0.45, -1, -0.45, -1, -0.62, -0.4); s.bezierCurveTo(-0.8, 0.3, -0.1, 0.5, 0, 1.5); }),
  leaf: curveGeo(s => { s.moveTo(0, 1); s.quadraticCurveTo(0.75, 0.1, 0, -1); s.quadraticCurveTo(-0.75, 0.1, 0, 1); }),
  heart: curveGeo(s => { s.moveTo(0, -0.9); s.bezierCurveTo(-1.5, 0.2, -0.7, 1.2, 0, 0.45); s.bezierCurveTo(0.7, 1.2, 1.5, 0.2, 0, -0.9); }),
  drop: curveGeo(s => { s.moveTo(0, 1.2); s.bezierCurveTo(0.9, -0.1, 0.6, -0.9, 0, -0.9); s.bezierCurveTo(-0.6, -0.9, -0.9, -0.1, 0, 1.2); }),
  bar: new THREE.PlaneGeometry(1, 1), shard: shapeGeo([[0, 1], [0.42, 0.15], [0, -1], [-0.42, 0.15]]),
};
// Near-white edges read as a glow around effects, so they are not drawn. Coloured edges are.
const pale = c => { if (c === true) return true; const { r, g, b } = new THREE.Color(c).convertLinearToSRGB(); return Math.min(r, g, b) > 0.8; };
// Characters also drew that rim by hand: a RIM-coloured copy just behind a slightly smaller shape. Those are hidden too.
const RIM = '#f8f6f0', fits = (big, small) => big >= small - 1e-4 && big <= small * 1.35 + 0.2;
export class FX {
  constructor(scene, camera, behind = scene) { this.scene = scene; this.behind = behind; this.cam = camera; this.pool = []; this.rims = []; this.n = 0; }
  begin() { this.n = 0; this.rims.length = 0; for (const m of this.pool) m.visible = false; }
  put(shape, color, x, y, z, size, { rot = 0, alpha = 1, sx = 1, sy = 1, edge } = {}) {
    if (size <= 0 || alpha <= 0) return;
    if (edge && !pale(edge)) this.put(shape, edge, x, y, z - 0.02, size + (edge === true ? 0.05 : 0.045), { rot, alpha, sx, sy });
    let m = this.pool[this.n++];
    if (!m) { m = new THREE.Mesh(GEO.dot, new THREE.MeshBasicMaterial({ transparent: true, depthTest: false, side: THREE.DoubleSide })); this.pool.push(m); }
    const home = z < 0 ? this.behind : this.scene; if (m.parent !== home) home.add(m);
    m.geometry = GEO[shape]; m.visible = true; m.renderOrder = this.n;
    m.material.color.set(color).convertLinearToSRGB(); m.material.opacity = alpha;
    m.position.set(x, y, z); m.quaternion.copy(this.cam.quaternion); m.rotateZ(rot); m.scale.set(size * sx, size * sy, 1);
    const w = size * sx, h = size * sy;
    if (color === RIM) this.rims.push({ m, shape, x, y, w, h });
    else if (this.rims.length) this.rims = this.rims.filter(r => {
      const rim = r.shape === shape && Math.abs(r.x - x) < 0.03 && Math.abs(r.y - y) < 0.03 && fits(r.w, w) && fits(r.h, h) && (r.w > w + 1e-3 || r.h > h + 1e-3);
      if (rim) r.m.visible = false; return !rim;
    });
  }
  line(color, a, b, w = 0.05, alpha = 1) {
    const dx = b[0] - a[0], dy = b[1] - a[1];
    this.put('bar', color, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, ((a[2] ?? 1) + (b[2] ?? 1)) / 2, 1, { rot: Math.atan2(dy, dx), sx: Math.hypot(dx, dy) + w * 0.5, sy: w, alpha });
  }
  bolt(color, a, b, seed = 0, w = 0.07, core = '#ffffff') {
    const n = 6, pts = [];
    for (let i = 0; i <= n; i++) { const k = i / n, j = i && i < n ? Math.sin(i * 12.9 + seed * 78.2) * 0.16 : 0; pts.push([a[0] + (b[0] - a[0]) * k + j, a[1] + (b[1] - a[1]) * k + j * 0.6, 1.4]); }
    for (const [c, s] of [[color, w], [core, w * 0.4]]) for (let i = 0; i < n; i++) this.line(c, pts[i], pts[i + 1], s);
  }
  burst(shape, color, [x, y, z = 1], n, radius, size, u, o = {}) {
    const k = 1 - (1 - u) ** 3, s = size * Math.sin(Math.PI * Math.min(1, u * 0.85 + 0.15));
    for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 + (o.turn ?? 0.3); this.put(shape, Array.isArray(color) ? color[i % color.length] : color, x + Math.cos(a) * radius * k, y + Math.sin(a) * radius * k, z, s, { rot: o.aim ? a - Math.PI / 2 : u * 3, ...o }); }
  }
}
// Effects shared by every character; a character can replace any of them through `fx`.
export const sharedFx = {
  sleep(f, { t, top }, c) { for (let i = 0; i < 3; i++) { const k = (t / 2.6 + i / 3) % 1, x = 0.62 + k * 0.5 + Math.sin(k * 6) * 0.08, y = Math.min(1.7, top * 0.72) + k * 0.9, s = 0.07 + k * 0.08, a = Math.sin(Math.PI * k); for (const [p, q] of [[[-s, s], [s, s]], [[s, s], [-s, -s]], [[-s, -s], [s, -s]]]) f.line('#5b5470', [x + p[0], y + p[1], 1.2], [x + q[0], y + q[1], 1.2], 0.04, a); } },
  load(f, { u, top }, c) { for (let i = 0; i < 8; i++) { const a = i / 8 * Math.PI * 2, k = ((u - i / 8) % 1 + 1) % 1; f.put('dot', c.accent, Math.sin(a) * 0.36, Math.min(2.2, top + 0.1) + Math.cos(a) * 0.36 * 0.8, -1, 0.035 + 0.055 * (1 - k), { edge: '#f8f6f0' }); } },
  volume(f, { u }, c) { for (const s of [-1, 1]) for (let i = 0; i < 3; i++) { const k = Math.sin(Math.PI * Math.min(1, Math.max(0, u * 1.5 - i * 0.18))); f.put('arc', c.accent, s * (0.75 + i * 0.2), 1.45, 1, 0.26 + i * 0.13, { rot: s < 0 ? Math.PI : 0, alpha: k }); } },
  gentle(f, { u, top }) { for (let i = 0; i < 4; i++) { const k = Math.min(1, Math.max(0, u * 1.5 - i * 0.15)); const s = i < 2 ? -1 : 1; f.put('heart', '#ff6f91', s * (0.85 + (i % 2) * 0.35) + Math.sin(k * 5 + i) * 0.06, top * 0.55 + k * 0.9, 1, 0.13 * Math.sin(Math.PI * k), { edge: '#f8f6f0' }); } },
  dizzy(f, { u, t, top }) { if (u > 0.45) for (let i = 0; i < 4; i++) { const a = t * 5 + i * Math.PI / 2, k = Math.sin(Math.PI * (u - 0.45) / 0.55); f.put('star5', '#ffc53d', Math.cos(a) * 0.72, Math.min(2.6, top + 0.12) + Math.sin(a) * 0.16, 1, 0.13 * k, { rot: t * 3, edge: '#f8f6f0' }); } },
  hop(f, { u }) { const k = Math.min(1, Math.max(0, (u - 0.72) / 0.28)); if (k) for (const s of [-1, 1]) for (let i = 0; i < 2; i++) f.put('dot', '#c9c4bb', s * (0.45 + k * (0.35 + i * 0.25)), 0.08 + Math.sin(Math.PI * k) * 0.12 * (i + 1), 0.4, 0.09 * (1 - k)); },
  skid(f, { u, heading }) { const x = Math.sin(heading), y = Math.cos(heading); for (let i = 0; i < 5; i++) { const k = (u - i * 0.07) / 0.55; if (k <= 0 || k >= 1) continue; const d = 0.35 + k * (0.5 + i * 0.1); f.put('dot', '#c9c4bb', x * d + (i % 2 ? 0.14 : -0.14) * y, 0.06 + Math.sin(Math.PI * k * 0.7) * 0.22 - y * d * 0.3, 0.5, 0.13 * Math.sin(Math.PI * k), { alpha: 0.9 }); } },
  chase(f, { u }) { for (let i = 0; i < 7; i++) { const k = (u * 1.25 - i * 0.12) / 0.32; if (k <= 0 || k >= 1) continue; const a = i * 2.1, d = 0.6 + k * 0.45; f.put('dot', '#c9c4bb', Math.cos(a) * d, 0.10 + Math.sin(Math.PI * k * 0.7) * 0.2 - Math.sin(a) * d * 0.34, Math.sin(a) > 0 ? 0.5 : -0.3, 0.12 * Math.sin(Math.PI * k)); } },
  // A sheet of paper; `sway` comes from the live motion.
  carry(f, { u, at, item, top, heading, warp, sway = 0 }, c, r) {
    const h = r.kind === 'biped' ? null : at(r.head ?? r.body), o = h ? null : warp([0.02, top + 0.66 + Math.abs(Math.sin(u * Math.PI * 2)) * 0.05, 0.1]), x = h ? h[0] + Math.sin(heading) * 0.62 : o[0], y = h ? Math.max(0.5, h[1] - 0.05 - Math.cos(heading) * 0.20) : o[1] - o[2] * 0.376 + 1.3 * 0.376 - 0.45, z = Math.cos(heading) < -0.2 && h ? -0.5 : 1.3, a = Math.sin(u * Math.PI * 2) * 0.07 + sway, C = Math.cos(a), S = Math.sin(a), k = h ? 0.82 : 1;
    const p = (dx, dy) => [x + (dx * C - dy * S) * k, y + (dx * S + dy * C) * k, z]; f.put('bar', '#aeb6c4', x, y, z, k, { rot: a, sx: 0.62, sy: 0.78 }); f.put('bar', '#ffffff', x, y, z, k, { rot: a, sx: 0.56, sy: 0.72 });
    for (let i = 0; i < 4; i++) f.put('bar', i ? '#c3cad6' : c.accent, ...p(i === 3 ? -0.07 : 0, 0.20 - i * 0.13), k, { rot: a, sx: i === 3 ? 0.26 : 0.40, sy: 0.05 });
  },
};
