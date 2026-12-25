// A ball on a string, dragged along the floor. World units: x right, y up, z toward the viewer. The floor slides back as the character moves on.
const N = 10, R = 0.26;
export class Toy {
  constructor(id = '') { this.kind = [...id].reduce((a, c) => a + c.charCodeAt(0), 0) % 4; this.on = 0; this.p = null; this.roll = 0; this.dir = 0; }
  step({ dt, push }, held, g) {
    this.on = Math.max(0, Math.min(1, this.on + (held ? dt / 0.14 : -dt / 0.35))); if (!this.on) { this.p = null; return false; }
    const T = [g.x, g.y, g.z]; if (!this.p) this.p = Array.from({ length: N }, (_, i) => { const q = [T[0] * (1 + i * 0.02) - i * 0.03, Math.max(0.03, T[1] - i * 0.1), T[2] + i * 0.02]; return { q, o: [...q] }; });
    const SEG = this.seg = Math.hypot(Math.max(0, g.y - R), 1.0) / (N - 1) * 1.08; // always long enough for the ball to stay down
    const n = Math.max(1, Math.ceil(dt / 0.005)), h = dt / n, p = this.p, sx = push[0] * h * 0.55, sz = push[1] * h * 0.9, b = p[N - 1], x0 = b.q[0], z0 = b.q[2];
    for (let k = 0; k < n; k++) {
      for (let i = 1; i < N; i++) { const { q, o } = p[i], end = i === N - 1, keep = end ? (q[1] < R + 0.02 ? 0.982 : 0.998) : 0.965; for (let a = 0; a < 3; a++) { const v = (q[a] - o[a]) * keep; o[a] = q[a]; q[a] += v; } q[0] -= sx; o[0] -= sx; q[2] -= sz; o[2] -= sz; q[1] -= 14 * h * h; }
      for (let r = 0; r < 18; r++) { p[0].q = [...T];
        for (let i = 0; i < N - 1; i++) { const a = p[i].q, c = p[i + 1].q, d = [c[0] - a[0], c[1] - a[1], c[2] - a[2]], l = Math.hypot(...d) || 1e-6; if (l < SEG) continue; const m = (l - SEG) / l, wa = i ? 1 : 0, wc = i === N - 2 ? 0.2 : 1, s = wa + wc; for (let e = 0; e < 3; e++) { a[e] += d[e] * m * wa / s; c[e] -= d[e] * m * wc / s; } }
        for (let i = 1; i < N; i++) { const f = i === N - 1 ? R : 0.03; if (p[i].q[1] < f) { p[i].q[1] = f; if (p[i].o[1] < f - 0.004) p[i].o[1] = f; } }
        const e = b.q, l = Math.hypot(e[0], e[2]); if (e[1] > R + 0.42) e[1] = R + 0.42; if (l < 0.78) { const m = 0.78 / Math.max(l, 0.05); e[0] = l < 0.05 ? -0.78 : e[0] * m; e[2] *= m; } }
    }
    const vx = b.q[0] - x0 + sx * n, vz = b.q[2] - z0 + sz * n; this.roll -= (vx - vz * 0.4) / R; return true;
  }
  draw(f, color) {
    const p = this.p, k = this.on, b = p[N - 1].q, s = R * k, c = '#fff3d6', z = b[2] < -0.05 ? -0.3 : 1.2, at = q => { const d = z < 0 ? -0.3 : 1.2; return [q[0], q[1] - (q[2] - d) * 0.376, d]; }; // same place on screen, sorted as a whole
    f.put('dot', '#2a2038', ...at([b[0], 0.02, b[2]]), s * 1.05, { sy: 0.42, alpha: 0.10 });
    for (let i = 0; i < N - 1; i++) { f.line(color, at(p[i].q), at(p[i + 1].q), 0.06 * k); f.put('dot', color, ...at(p[i].q), 0.03 * k); }
    const [x, y] = at(b); f.put('dot', color, x, y, z, s); this.pattern(f, x, y, z, s, c);
  }
  pattern(f, x, y, z, s, c) { // yarn, spots, star or beach ball
    const a = this.roll, C = Math.cos(a), S = Math.sin(a), at = (u, v) => [x + (u * C - v * S) * s, y + (u * S + v * C) * s, z];
    if (this.kind === 0) for (const o of [-0.45, 0, 0.45]) f.put('bar', c, ...at(0, o), 1, { rot: a, sx: s * 1.75 * Math.sqrt(1 - o * o), sy: s * 0.13 });
    else if (this.kind === 1) for (let i = 0; i < 5; i++) f.put('dot', c, ...at(Math.cos(i * 1.2566) * 0.55, Math.sin(i * 1.2566) * 0.55), s * 0.2);
    else if (this.kind === 2) f.put('star5', c, x, y, z, s * 0.66, { rot: a });
    else { f.put('halo', c, x, y, z, s * 0.62); f.put('bar', c, x, y, z, 1, { rot: a, sx: s * 1.1, sy: s * 0.14 }); f.put('bar', c, x, y, z, 1, { rot: a + Math.PI / 2, sx: s * 1.1, sy: s * 0.14 }); }
  }
}
