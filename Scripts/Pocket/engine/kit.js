import * as THREE from 'three';
import { toon } from './render.js';
// Modelling helpers. Units: about 2 tall, feet at y=0, +z is the character's front, +x its left.
export const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z);
const place = (o, at, rot) => { if (at) o.position.set(...at); if (rot) o.rotation.set(...rot); return o; };
export class Kit {
  constructor() { this.mats = new Map(); this.eyes = []; }
  mat(color, o = {}) {
    if (color?.isMaterial) return color;
    const key = color + JSON.stringify(o);
    if (!this.mats.has(key)) this.mats.set(key, toon(color, o));
    return this.mats.get(key);
  }
  mesh(geo, color, { at, rot, scale, ...m } = {}) {
    const o = place(new THREE.Mesh(geo, this.mat(color, m)), at, rot);
    if (scale) o.scale.set(...(Array.isArray(scale) ? scale : [scale, scale, scale]));
    return o;
  }
  joint(at, rot) { return place(new THREE.Group(), at, rot); }
  ball(color, [x, y, z], o) { return this.mesh(new THREE.SphereGeometry(1, 36, 24).scale(x, y, z), color, o); }
  box(color, [x, y, z], o = {}) {
    const r = o.round ?? Math.min(x, y, z) * 0.25, s = new THREE.Shape(), a = x / 2 - r, b = y / 2 - r;
    s.absarc(a, b, r, 0, Math.PI / 2); s.absarc(-a, b, r, Math.PI / 2, Math.PI);
    s.absarc(-a, -b, r, Math.PI, Math.PI * 1.5); s.absarc(a, -b, r, Math.PI * 1.5, Math.PI * 2);
    const g = new THREE.ExtrudeGeometry(s, { depth: Math.max(0.001, z - 2 * r), bevelSize: 0.001, bevelThickness: r, bevelSegments: 4, curveSegments: 6 });
    g.translate(0, 0, -(z - 2 * r) / 2); const { round, ...rest } = o; return this.mesh(g, color, rest);
  }
  cone(color, r, h, o) { return this.mesh(new THREE.ConeGeometry(r, h, 28).translate(0, h / 2, 0), color, o); }
  // Tapered limb hanging down -y from its joint.
  limb(color, r0, r1, len, o) {
    const p = [];
    for (let i = 0; i <= 8; i++) { const a = i / 8 * Math.PI / 2; p.push(new THREE.Vector2(Math.sin(a) * r1, -len - Math.cos(a) * r1)); }
    for (let i = 0; i <= 8; i++) { const a = i / 8 * Math.PI / 2; p.push(new THREE.Vector2(Math.cos(a) * r0, Math.sin(a) * r0)); }
    return this.mesh(new THREE.LatheGeometry(p, 24), color, o);
  }
  lathe(color, pts, o) { return this.mesh(new THREE.LatheGeometry(pts.map(p => new THREE.Vector2(...p)), 32), color, o); }
  tube(color, pts, r, o) { return this.mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(p => V(...p))), 32, r, 12), color, o); }
  ring(color, r, w, o) { return this.mesh(new THREE.TorusGeometry(r, w, 12, 40), color, o); }
  // Smooth flat plate from 2D points: ears, wings, fins, capes, leaves.
  plate(color, pts, depth = 0.05, { sharp = false, ...o } = {}) {
    const s = new THREE.Shape(), v = pts.map(p => new THREE.Vector2(...p));
    if (sharp) s.setFromPoints(v); else {
      const n = v.length, mid = (a, b) => a.clone().add(b).multiplyScalar(0.5), m0 = mid(v[n - 1], v[0]);
      s.moveTo(m0.x, m0.y); v.forEach((p, i) => { const m = mid(p, v[(i + 1) % n]); s.quadraticCurveTo(p.x, p.y, m.x, m.y); });
    }
    const b = depth * 0.35, g = new THREE.ExtrudeGeometry(s, { depth, bevelSize: b, bevelThickness: b, bevelSegments: 2, curveSegments: 14 });
    return this.mesh(g.translate(0, 0, -depth / 2), color, o);
  }
  // Tapered chain for tails, ribbons and antennae. Returns joints root-to-tip; attach the first.
  chain(color, radii, step, o = {}) {
    const js = radii.map((r, i) => {
      const j = this.joint(i ? [0, 0, -step] : o.at);
      j.add(this.limb(color, r, radii[i + 1] ?? r * 0.4, step, { rot: [Math.PI / 2, 0, 0], ...(o.mat || {}) })); return j;
    });
    js.forEach((j, i) => i && js[i - 1].add(j)); return js;
  }
  // Eye on a head of radii `head`. yaw/pitch in radians choose where it sits.
  eye({ head, yaw = 0.42, pitch = 0.05, r = 0.12, tall = 1.25, white, iris = '#1d1626', glint = '#ffffff', glow = 1, lid = iris, pupil = 0.62 }) {
    const g = new THREE.Group(), [a, b, c] = head, cp = Math.cos(pitch);
    const p = V(Math.sin(yaw) * cp * a, Math.sin(pitch) * b, Math.cos(yaw) * cp * c);
    g.position.copy(p); g.lookAt(p.clone().add(V(p.x / a / a, p.y / b / b, p.z / c / c)));
    const open = new THREE.Group(), look = new THREE.Group(); g.add(open); open.add(look);
    if (white) open.add(this.ball(white, [r, r * tall, r * 0.3], { glow }));
    const k = white ? pupil : 1;
    look.add(this.ball(iris, [r * k, r * k * tall, r * 0.42], { glow }));
    look.add(this.ball(glint, [r * 0.3 * k, r * 0.34 * k, r * 0.16], { at: [-r * 0.28 * k, r * 0.42 * k * tall, r * 0.40], glow, part: 251 }));
    const arc = up => { const q = []; for (let i = 0; i <= 10; i++) { const t = i / 5 - 1; q.push([t * r * 1.1, up * (1 - t * t) * r * 0.8 - up * r * 0.3, r * 0.2]); } return this.tube(lid, q, r * 0.2, { glow }); };
    const happy = arc(1), shut = arc(-1); happy.visible = shut.visible = false; g.add(happy, shut);
    this.eyes.push({ g, open, look, happy, shut, r }); return g;
  }
}
