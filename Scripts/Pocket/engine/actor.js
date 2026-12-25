import * as THREE from 'three';
import { Kit, V } from './kit.js';
import { FX, sharedFx } from './fx.js';
import { CLIPS, base, tools } from './motion.js';
import { Toy } from './toy.js';
import { jelly, look } from './render.js';
const JOINTS = ['root', 'spin', 'body', 'head', 'jaw', 'mouth', 'earL', 'earR', 'armL', 'armR', 'legL', 'legR', 'legFL', 'legFR', 'legBL', 'legBR', 'tail', 'wings', 'cape', 'extra'];
// Joints whose parts bend out of the body instead of hinging on it.
const SOFT = ['head', 'earL', 'earR', 'armL', 'armR', 'legL', 'legR', 'legFL', 'legFR', 'legBL', 'legBR', 'tail', 'wings', 'cape'];
// Clips where the paw may wander for the look of it; the click point then stays where the paw rests.
const ROAM = new Set(['run', 'skid', 'chase', 'hop', 'roll', 'dizzy', 'gentle', 'scroll', 'special', 'both', 'volume']);
export class Actor {
  constructor(def, stage) {
    this.def = def; this.stage = stage; this.fx = new FX(stage.over, stage.camera, stage.behind);
    const k = new Kit(), r = this.r = def.build(k, tools);
    r.kind = def.rig; r.eyes = k.eyes; r.mid ??= 0.85;
    // turn (heading) > root > spin (pivot at body centre) > body
    this.turn = new THREE.Group(); r.root = new THREE.Group(); r.spin = new THREE.Group(); r.spin.position.y = r.mid;
    this.turn.scale.setScalar(def.size ?? 1); this.turn.add(r.root); r.root.add(r.spin); r.body.position.y -= r.mid; r.spin.add(r.body);
    stage.scene.add(this.turn);
    r.settle = a => {
      const { rot, mv } = tools;
      if (r.sink) return r.sink(a);
      if (def.rig === 'quad') { mv(r.body, 0, -0.13 * a); for (const l of [r.legFL, r.legFR]) rot(l, -0.62 * a); for (const l of [r.legBL, r.legBR]) rot(l, 0.55 * a); }
      else if (def.rig === 'biped') { const f = Math.min(1, a); mv(r.body, 0, -(r.legLen ?? 0.45) * 0.82 * f); rot(r.legL, -1.42 * f, 0, 0.12 * f); rot(r.legR, -1.42 * f, 0, -0.12 * f); }
      else mv(r.body, 0, -0.10 * a);
    };
    this.nodes = [];
    for (const j of JOINTS) for (const o of [r[j]].flat()) if (o) this.nodes.push(o);
    for (const e of k.eyes) this.nodes.push(e.look);
    this.rest = this.nodes.map(o => [o.position.clone(), o.quaternion.clone(), o.scale.clone()]);
    this.skin(def, r);
    // Everything trails the pose a little; the further from the body, the looser it is.
    const loose = new Map(); for (const [names, hz, damp] of [[['body'], 9, 0.72], [['head'], 6.5, 0.55], [['earL', 'earR'], 5, 0.34], [['armL', 'armR', 'legL', 'legR', 'legFL', 'legFR', 'legBL', 'legBR'], 9, 0.62], [['wings', 'cape'], 5.5, 0.42], [['jaw', 'mouth'], 12, 0.8]]) for (const n of names) [r[n]].flat().forEach((j, i) => j && loose.set(j, [Math.max(3, hz - i * 0.5), damp]));
    r.tail?.forEach((j, i) => loose.set(j, [Math.max(2.6, 5.5 - i * 0.7), 0.38]));
    this.springs = this.nodes.flatMap(o => loose.has(o) ? [{ o, w: loose.get(o)[0] * Math.PI * 2 / Math.sqrt(look.loose), z: loose.get(o)[1] / Math.sqrt(look.loose), q: o.quaternion.clone(), v: V(), p: o.position.clone(), pv: V(), s: o.scale.clone(), sv: V() }] : []);
    this.body = { x: 0, vx: 0, z: 0, vz: 0, t: 1, vt: 0, w: 0, vw: 0 }; this.live = false;
    // Height of the resting character, so shared effects can sit above any head.
    this.apply('idle', { clip: 'idle', u: 0, t: 0.4, time: 0.4, heading: 0 }); this.turn.updateMatrixWorld(true);
    const box = new THREE.Box3(); this.turn.traverseVisible(o => { if (o.isMesh) box.expandByObject(o); }); this.top = Math.min(2.5, Math.max(1.5, box.max.y)); r.tall = box.max.y / (def.size ?? 1);
    this.findPaw(r);
    this.shadow = new THREE.Mesh(new THREE.CircleGeometry(1, 40), new THREE.MeshBasicMaterial({ color: '#2a2038', transparent: true, opacity: 0.10, depthWrite: false }));
    this.shadow.rotation.x = -Math.PI / 2;
    this.under = new THREE.Scene(); this.under.add(this.shadow); stage.under = this.under;
  }
  skin(def, r) {
    this.turn.updateMatrixWorld(true); const soft = new Map(), v = V(), inv = new THREE.Matrix4();
    for (const n of SOFT) for (const j of [r[n]].flat()) if (j?.isObject3D && j.parent) soft.set(j, { j, p0: j.position.clone(), q0: j.quaternion.clone(), far: 0, kid: 9 });
    const owner = o => { for (let a = o.parent; a; a = a.parent) if (soft.has(a)) return soft.get(a); };
    for (const s of soft.values()) { const up = owner(s.j); if (up) up.kid = Math.min(up.kid, s.j.getWorldPosition(V()).distanceTo(up.j.getWorldPosition(V()))); }
    const meshes = []; this.turn.traverse(o => { if (o.isMesh && o.material.uniforms?.uSkin) meshes.push([o, owner(o)]); });
    for (const [o, s] of meshes) if (s) { inv.copy(s.j.matrixWorld).invert().multiply(o.matrixWorld); const a = o.geometry.attributes.position; for (let i = 0; i < a.count; i += 5) s.far = Math.max(s.far, v.fromBufferAttribute(a, i).applyMatrix4(inv).length()); }
    const q = new THREE.Quaternion(), one = new THREE.Matrix4();
    this.owners = new Map(meshes);
    for (const [o, s] of meshes) o.onBeforeRender = (_, __, ___, ____, m) => {
      const u = m.uniforms; m.uniformsNeedUpdate = true; if (!s) { u.uSkin.value = 0; return; }
      const { j } = s; u.uSkin.value = 1; u.uParent.value.copy(j.parent.matrixWorld); u.uP0.value.copy(s.p0); u.uP1.value.copy(j.position);
      // mesh > joint space (keeping the joint's scale), then the joint's resting turn
      u.uLocal.value.copy(j.matrixWorld).invert().multiply(o.matrixWorld).premultiply(one.compose(V(), s.q0, j.scale));
      q.copy(j.quaternion).multiply(s.q0.clone().invert()); if (q.w < 0) q.set(-q.x, -q.y, -q.z, -q.w);
      const h = Math.hypot(q.x, q.y, q.z), t = u.uTurn.value; if (h < 1e-5) t.set(0, 1, 0, 0); else t.set(q.x / h, q.y / h, q.z / h, 2 * Math.atan2(h, q.w));
      const end = Math.min(s.far * 0.62, s.kid * 0.9); u.uReach.value.set(end * 0.12, Math.max(0.02, end));
    };
  }
  dispose() { this.stage.scene.remove(this.turn); this.fx.pool.forEach(m => m.removeFromParent()); this.turn.traverse(o => { o.geometry?.dispose(); o.material?.dispose(); }); }
  reset() { this.nodes.forEach((o, i) => { const [p, q, s] = this.rest[i]; o.position.copy(p); o.quaternion.copy(q); o.scale.copy(s); }); this.r.eyes.forEach(e => { e.open.visible = true; e.happy.visible = e.shut.visible = false; }); }
  apply(clip, p) { this.reset(); (this.def.clips?.[clip] ?? base[clip])(this.r, p, tools, () => base[clip](this.r, p)); this.def.always?.(this.r, p, tools); }
  // Follow the pose on springs. `push` is the pointer's velocity in body heights per second, `kick` its change.
  follow(dt, push = [0, 0], kick = [0, 0]) {
    const n = Math.max(1, Math.ceil(dt / 0.008)), h = dt / n, q = new THREE.Quaternion(), d = V(), e = V();
    for (const s of this.springs) {
      const gq = s.o.quaternion, gp = s.o.position, gs = s.o.scale, tail = this.r.tail?.includes(s.o), ear = s.o === this.r.earL || s.o === this.r.earR, big = tail ? 0.5 : ear ? 0.32 : 0;
      for (let i = 0; i < n; i++) {
        q.copy(gq).multiply(s.q.clone().invert()); if (q.w < 0) q.set(-q.x, -q.y, -q.z, -q.w);
        const m = Math.hypot(q.x, q.y, q.z), a = 2 * Math.atan2(m, q.w); d.set(q.x, q.y, q.z).multiplyScalar(m > 1e-6 ? a / m : 0);
        s.v.addScaledVector(d, s.w * s.w * h).multiplyScalar(Math.exp(-2 * s.z * s.w * h));
        if (big) { const c = Math.cos(this.turn.rotation.y), k = Math.sin(this.turn.rotation.y); s.v.x -= (kick[0] * k + kick[1] * c) * big * h * 9; s.v.y += (kick[0] * c - kick[1] * k) * big * h * 9; }
        const l = s.v.length(); if (l > 34) s.v.multiplyScalar(34 / l);
        if (l > 1e-5) s.q.premultiply(q.setFromAxisAngle(e.copy(s.v).divideScalar(l), Math.min(l, 34) * h)).normalize();
        for (const [x, v, g] of [[s.p, s.pv, gp], [s.s, s.sv, gs]]) { v.addScaledVector(d.copy(g).sub(x), s.w * s.w * h).multiplyScalar(Math.exp(-2 * Math.max(s.z, 0.5) * s.w * h)); x.addScaledVector(v, h); }
      }
      s.o.quaternion.copy(s.q); s.o.position.copy(s.p); s.o.scale.copy(s.s);
    }
    const b = this.body, lim = (x, m) => m * Math.tanh(x / m), sp = Math.hypot(...push);
    const go = (k, v, g, w, z) => { for (let i = 0; i < n; i++) { b[v] += (g - b[k]) * w * w * h; b[v] *= Math.exp(-2 * z * w * h); b[k] += b[v] * h; } };
    const L = look.loose; go('x', 'vx', L * lim(-push[0] * 0.055 - kick[0] * 0.012, 0.42), 17 / Math.sqrt(L), 0.36 / L); go('z', 'vz', L * lim(-push[1] * 0.045 - kick[1] * 0.012, 0.30), 17 / Math.sqrt(L), 0.36 / L);
    go('t', 'vt', 1 - L * lim(sp * 0.014, 0.10), 20 / Math.sqrt(L), 0.34 / L); go('w', 'vw', L * lim(kick[0] * 0.004, 0.10), 15 / Math.sqrt(L), 0.22);
  }
  warp(p) { const h = Math.max(p.y, 0), t = h * h / (h + 0.9), k = jelly.tall.value; p.x += jelly.lean.value.x * t; p.z += jelly.lean.value.y * t; p.y *= k; p.x *= 1 + (1 - k) * 0.5; p.z *= 1 + (1 - k) * 0.5; p.x += Math.sin(h * 2.4) * jelly.wob.value * h * 0.4; return p; }
  grip() { const r = this.r, j = r.armR ?? r.armL; return this.warp(j ? j.localToWorld(V(0, -0.42, 0.05)) : r.body.localToWorld(V(0, 0, 0.1)).setY(0.45)); }
  reach(s) { const end = Math.min(s.far * 0.62, s.kid * 0.9); return [end * 0.12, Math.max(0.02, end)]; }
  // Where a point of a mesh is drawn, before the body's lean: the same bend as the shader's.
  drawn(o, p) {
    const s = this.owners.get(o), v = p.clone().applyMatrix4(o.matrixWorld); if (!s) return v;
    const { j } = s, q = v.applyMatrix4(j.matrixWorld.clone().invert()).multiply(j.scale).applyQuaternion(s.q0), [a, b] = this.reach(s), x = Math.min(1, Math.max(0, (q.length() - a) / (b - a))), w = x * x * (3 - 2 * x);
    const t = j.quaternion.clone().multiply(s.q0.clone().invert()); if (t.w < 0) t.set(-t.x, -t.y, -t.z, -t.w); const h = Math.hypot(t.x, t.y, t.z);
    if (h > 1e-5) q.applyAxisAngle(V(t.x / h, t.y / h, t.z / h), 2 * Math.atan2(h, t.w) * w);
    return q.add(s.p0.clone().lerp(j.position, w)).applyMatrix4(j.parent.matrixWorld);
  }
  // The pointing paw: the lowest, most forward part of the left hand or front paw (or of the body, for pals without either), as the resting pal shows it.
  findPaw(r) {
    const seen = o => { for (let a = o; a; a = a.parent) if (!a.visible || a.scale.x < 0.05) return false; return true; };
    const v = V(), mid = V(); this.turn.rotation.y = 0.45; this.turn.updateMatrixWorld(true); let best = null;
    for (const j of [r.armL, r.legFL, r.legL, r.body]) {
      if (!j || best) continue; let top = -Infinity;
      j.traverse(o => { if (!o.isMesh || !this.owners.has(o) || !seen(o)) return; const a = o.geometry.attributes.position; for (let i = 0; i < a.count; i++) { v.fromBufferAttribute(a, i); const w = this.drawn(o, v), s = w.x * 0.55 + w.z * 0.35 - w.y; if (s > top) { top = s; best = [o, v.clone()]; } } });
    }
    const [o, at] = best; o.geometry.computeBoundingBox(); o.geometry.boundingBox.getCenter(mid); this.paw = o; this.pawAt = at.lerp(mid, 0.18); // just inside the edge, so it is always on the pal
    this.turn.rotation.y = 0; this.turn.updateMatrixWorld(true); this.pawRest = this.drawn(o, this.pawAt); this.pin = null; this.gap = [0, 0]; this.free = null;
  }
  spotOf(p) { p.project(this.stage.camera); return [(p.x + 1) / 2, (1 - p.y) / 2]; } // as a fraction of the picture, from its top left
  pawNow() { return this.spotOf(this.warp(this.drawn(this.paw, this.pawAt))); }
  // Where the click point belongs in the picture: exactly on the paw. During big moves it holds the paw's resting place, and glides between the two.
  hotspot(dt, clip, heading, speed = 0) {
    const free = clip === 'walk' ? speed > (this.free ? 200 : 300) : ROAM.has(clip), goal = free ? this.spotOf(this.pawRest.clone().applyAxisAngle(V(0, 1, 0), heading)) : this.pawNow();
    if (this.free !== null && free !== this.free) this.gap = this.pin.map((p, i) => p - goal[i]);
    this.free = free; this.gap = this.gap.map(g => g * Math.exp(-dt / 0.035)); return this.pin = goal.map((p, i) => p + this.gap[i]);
  }
  settleNow() { for (const s of this.springs) { s.q.copy(s.o.quaternion); s.p.copy(s.o.position); s.s.copy(s.o.scale); s.v.set(0, 0, 0); s.pv.set(0, 0, 0); s.sv.set(0, 0, 0); } }
  // cur/prev: {clip, u, t}; mix 0..1 blends from prev to cur; heading in radians, 0 faces the viewer.
  pose(cur, heading = 0.45, prev, mix = 1, time = cur.t, move) {
    const p = { ...cur, time, heading };
    if (prev && mix < 1) {
      this.apply(prev.clip, { ...prev, time, heading });
      const from = this.nodes.map(o => [o.position.clone(), o.quaternion.clone(), o.scale.clone()]);
      this.apply(cur.clip, p); const k = tools.ease(mix);
      this.nodes.forEach((o, i) => { const [a, q, s] = from[i]; o.position.lerpVectors(a, o.position.clone(), k); o.quaternion.copy(q.clone().slerp(o.quaternion, k)); o.scale.lerpVectors(s, o.scale.clone(), k); });
    } else this.apply(cur.clip, p);
    this.turn.rotation.y = heading;
    if (move) { if (!this.live) { this.live = true; this.settleNow(); } this.follow(move.dt, move.push, move.kick); jelly.lean.value.set(this.body.x, this.body.z); jelly.tall.value = this.body.t; jelly.wob.value = this.body.w; }
    else { jelly.lean.value.set(0, 0); jelly.tall.value = 1; jelly.wob.value = 0; }
    this.turn.updateMatrixWorld(true);
    const dir = V(), eye = V(0, 0.352, 0.936); for (const e of this.r.eyes) { e.g.getWorldDirection(dir); e.g.visible = dir.dot(eye) > 0.24; } // no slivers from the side
    const lift = Math.max(0, this.r.body.position.y - this.rest[this.nodes.indexOf(this.r.body)][0].y) + (this.def.hover ?? 0), w = (this.def.shadow ?? 0.60) * (this.def.size ?? 1) * (1 - Math.min(0.5, lift * 0.35));
    this.shadow.scale.set(w, w * 0.8, 1); this.shadow.position.set(0.05, 0.01, 0);
    const toy = move && (this.toy ??= new Toy(this.def.id)).step(move, cur.clip === 'drag', this.grip());
    this.fx.begin(); if (toy) this.toy.draw(this.fx, this.def.accent);
    if (!(toy && cur.clip === 'drag')) (this.def.fx?.[cur.clip] ?? sharedFx[cur.clip])?.(this.fx, { ...p, sway: -this.body.x * 0.8 * !!move, warp: a => this.warp(V(...a)).toArray(), top: this.top, at: j => this.warp((Array.isArray(j) ? j.at(-1) : j).getWorldPosition(V())).toArray() }, this.def, this.r);
    this.def.aura?.(this.fx, { ...p, at: j => this.warp((Array.isArray(j) ? j.at(-1) : j).getWorldPosition(V())).toArray() }, this.r);
  }
}
// Turns raw input into clips, headings and crossfades.
export class Director {
  constructor() { this.time = 0; this.clip = 'idle'; this.start = 0; this.prev = null; this.fade = 1; this.heading = 0.45; this.target = 0.45; this.speed = 0; this.quiet = 0; this.held = false; this.busy = false; this.scrollT = -9; this.turns = []; this.size = 190; this.goal = [0, 0]; this.push = [0, 0]; this.way = [0, 0]; this.item = null; this.idles = 0; this.rand = Math.random; }
  play(clip, force) { if (clip === this.clip && !force) return; this.prev = { clip: this.clip, ...this.phase(this.clip, this.start) }; this.clip = clip; this.start = this.time; this.fade = 0; }
  phase(clip, start) { const [d, loop] = CLIPS[clip], t = this.time - start; return { t, u: loop ? (t / d) % 1 : Math.min(1, t / d) }; }
  get oneShot() { return !CLIPS[this.clip][1] && this.time - this.start < CLIPS[this.clip][0]; }
  wakeUp() { const asleep = this.clip === 'sleep'; this.quiet = 0; if (asleep) this.play('wake'); return asleep; }
  move(dx, dy, dt) {
    // Always face the way it is going. The last few points of travel decide, so slow one-pixel steps count too. Screen y points down, so moving down faces the viewer.
    const fade = Math.exp(-dt / 0.12); this.way = [this.way[0] * fade + dx, this.way[1] * fade + dy]; if (Math.hypot(...this.way) > 2.2) this.target = Math.atan2(...this.way);
    const d = Math.hypot(dx, dy); if (d < 0.5) return; const k = 4.1 / this.size / Math.max(dt, 0.004); this.goal = [this.goal[0] * 0.5 + dx * k * 0.5, this.goal[1] * 0.5 + dy * k * 0.5];
    this.speed += (d / Math.max(dt, 0.004) - this.speed) * 0.35; this.wakeUp();
    const s = Math.sign(dx); // direction reversals inside a short window count as a shake
    if (Math.abs(dx) > 7 && s !== this.lastS) { this.lastS = s; this.turns.push(this.time); this.turns = this.turns.filter(t => this.time - t < 0.9); if (this.turns.length >= 5 && !['gentle', 'dizzy'].includes(this.clip)) { this.play(this.speed > 2600 ? 'dizzy' : 'gentle'); this.turns = []; } }
  }
  press(b) { if (!this.wakeUp() || true) { this.held = b === 'left'; if (this.clip !== 'dizzy') this.play({ left: 'left', right: 'right' }[b] ?? 'both', true); } }
  release() { this.held = false; this.item = null; }
  double() { this.wakeUp(); this.play('hop', true); }
  take(kind) { this.wakeUp(); this.item = kind; this.held = true; } // something real is being dragged: 'file' or 'text'
  scroll() { this.wakeUp(); this.scrollT = this.time; }
  volume() { this.wakeUp(); this.play('volume', this.time - this.start > 0.45); }
  special() { this.wakeUp(); this.play('special', true); }
  tick(dt) {
    this.time += dt; this.quiet += dt; this.fade = Math.min(1, this.fade + dt / 0.13);
    if (this.quiet > 0.07) this.speed *= Math.exp(-dt * 14);
    let d = this.target - this.heading; d = Math.atan2(Math.sin(d), Math.cos(d)); this.heading += d * (1 - Math.exp(-dt * 13));
    if (this.quiet > 0.3) this.way = [0, 0], this.target += (0.45 - Math.atan2(Math.sin(this.target), Math.cos(this.target))) * (1 - Math.exp(-dt * 9)); // back to showing its paw as soon as it stops
    const v = this.speed, restless = ['look', 'stretch', 'roll', 'chase', 'skid', 'hop'].includes(this.clip) && this.quiet < 0.02 && v > 60; // moving again cuts these short
    if (this.quiet < 1) this.idles = 0;
    if (this.clip === 'run' && this.quiet > 0.045 && this.time - this.start > 0.2) this.play('skid');
    else if (!this.oneShot && !this.busy && !this.held) for (const [n, at, moves] of [[0, 3.6, ['look', 'look', 'stretch']], [1, 10.5, ['stretch', 'roll', 'chase', 'hop']], [2, 14.5, ['look', 'roll']]]) if (this.idles === n && this.quiet > at) { this.idles++; this.play(moves[Math.floor(this.rand() * moves.length)]); break; }
    if (!this.oneShot || restless) {
      this.play(this.time - this.scrollT < 0.22 ? 'scroll' : this.item ? 'carry' : this.held && v > 25 ? 'drag' : v > 950 ? 'run' : v > 25 ? 'walk' : this.busy ? 'load' : this.quiet > 25 ? 'sleep' : this.quiet > 17 ? 'lie' : this.quiet > 7 ? 'sit' : 'idle');
    }
    if (this.quiet > 0.03) this.goal = this.goal.map(g => g * Math.exp(-dt * 30));
    const old = this.push; this.push = old.map((p, i) => p + (this.goal[i] - p) * (1 - Math.exp(-dt * 22))); const kick = this.push.map((p, i) => Math.max(-60, Math.min(60, (p - old[i]) / Math.max(dt, 0.004) * 0.12)));
    return { move: { dt, push: this.push, kick }, cur: { clip: this.clip, item: this.item, pace: Math.min(1, v / 260), ...this.phase(this.clip, this.start) }, prev: this.prev, mix: this.fade, heading: this.heading };
  }
}
