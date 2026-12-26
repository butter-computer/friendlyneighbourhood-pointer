// Browser equivalent of Motion.frame and GroundTrack. Distances are in CSS
// points. Use one clock for both gaits so a change of pace doesn't reset a paw.
export const clamp = (x, lo, hi) => Math.max(lo, Math.min(hi, x))
export const damp = (a, b, k, dt) => a + (b - a) * (1 - Math.exp(-k * dt))
const wrap = (x) => Math.atan2(Math.sin(x), Math.cos(x))
const ease = (x) => x * x * (3 - 2 * x)
export class Motion {
  yaw = 0.52
  heading = 0.52
  turn = 0
  vx = 0
  vy = 0
  speed = 0
  velocity = 0
  sprint = false
  dwell = 0
  blend = 0
  phase = 0
  cadence = 0
  travel = 0
  still = 1
  mirror = false
  lock() {
    this.heading = this.yaw
    this.turn = this.vx = this.vy = 0
  }
  step(dt, dx, dy, rest, locked, compact) {
    const dist = Math.hypot(dx, dy)
    this.velocity = damp(this.velocity, Math.min(2400, dist / dt), 20, dt)
    const quick = clamp((this.velocity - 110) / 320, 0, 1)
    if (locked) this.lock()
    else {
      if (dx * this.vx + dy * this.vy < -0.6 * dist * Math.hypot(this.vx, this.vy)) this.vx = this.vy = 0
      const decay = Math.exp(-dt * (8.33 + 28 * quick))
      this.vx = this.vx * decay + dx
      this.vy = this.vy * decay + dy
      const stroke = Math.hypot(this.vx, this.vy)
      if (dist > 0.001 && stroke > 2.6) {
        const bearing = Math.atan2(0.72 * this.vx, this.vy)
        let arc = wrap(bearing - this.heading)
        if (Math.abs(arc) > 2.94 && Math.sin(this.heading) * arc > 0) arc -= Math.sign(arc) * 2 * Math.PI
        const limit =
          dist *
          (0.018 +
            0.105 * clamp((stroke - 3) / 10, 0, 1) +
            0.15 * clamp((stroke - 4) / 3, 0, 1) +
            0.18 * quick)
        this.heading += clamp(arc, -limit, limit)
      }
    }
    this.still = dist > 0.01 ? 0 : this.still + dt
    if (!locked && this.still > 0.7) this.heading += damp(0, wrap(rest - this.heading), 10, dt)
    const delta = wrap(this.heading - this.yaw)
    const rate = 6 + 24 * quick
    this.turn = damp(this.turn, clamp(delta * (9 + 5 * quick), -rate, rate), 34, dt)
    const change = this.turn * dt
    this.yaw += change * delta >= 0 && Math.abs(change) > Math.abs(delta) ? delta : change
    if (Math.abs(Math.sin(this.yaw)) > 0.06) this.mirror = Math.sin(this.yaw) < 0

    this.speed = damp(this.speed, Math.min(560, dist / dt), 12, dt)
    const crossing = this.sprint ? this.speed < 145 : this.speed > 230
    this.dwell = crossing ? this.dwell + dt : 0
    if (this.dwell >= (this.sprint ? 0.095 : 0.065)) {
      this.sprint = !this.sprint
      this.dwell = 0
    }
    this.blend = clamp(this.blend + dt * (this.sprint ? 4.2 : -4.8), 0, 1)
    this.travel = Math.min(18, this.travel * Math.exp(-6 * dt) + dist)
    const walk = 0.96 + 2.23 * Math.min(1, this.speed / 230) ** 0.82 + (compact ? 0.12 : 0)
    const run = 3.28 + clamp((this.speed - 230) / 340, 0, 0.88)
    const rhythm = walk + (run - walk) * ease(this.blend)
    this.cadence = damp(
      this.cadence,
      this.still < 0.092 ? rhythm * Math.min(1, this.speed / 20) : 0,
      22,
      dt,
    )
    this.phase = (this.phase + dt * this.cadence) % 1
  }
  get angle() {
    return Math.acos(Math.cos(this.yaw)) / Math.PI
  }
  get walking() {
    return this.travel > 2.5 && this.still < 0.092
  }
  get turning() {
    return Math.abs(wrap(this.heading - this.yaw)) > 0.016 || Math.abs(this.turn) > 0.15
  }
}

// A short lead-in or one extra lap shouldn't prevent a circle gesture.
// Signed area rejects back-and-forth strokes (Sources/CircleLove.swift).
export function loop(points) {
  let tail = 0
  for (let end = points.length - 1; end >= 8; end--) {
    const p = points[end]
    if (points.at(-1).t - p.t > 180) break
    let x = 0,
      y = 0,
      length = 0,
      twiceArea = 0
    for (let i = end - 1; i >= 0; i--) {
      const nx = points[i].x - p.x,
        ny = points[i].y - p.y
      length += Math.hypot(nx - x, ny - y)
      twiceArea += x * ny - y * nx
      x = nx
      y = ny
      if (end - i < 8 || length < 76 || tail > length * 0.22) continue
      const gap = Math.hypot(x, y)
      if (gap <= length * 0.135 && 2 * Math.PI * Math.abs(twiceArea) > 0.72 * (length + gap) ** 2)
        return true
    }
    tail += Math.hypot(p.x - points[end - 1].x, p.y - points[end - 1].y)
  }
  return false
}
