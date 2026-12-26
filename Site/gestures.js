// Tap and grip rows follow Scripts/WebPals/main.swift. Each bank covers
// the same thirteen headings, so a press never resets the current view.
export const tapDuration = { left: 400, right: 400, both: 500 }
export function tapFrame(kind, elapsed, view, extended) {
  const frame = Math.max(0, Math.floor((elapsed * 60) / 1000))
  if (kind === 'both') return ['grip', view, Math.min(29, frame)]
  const column = extended && frame < 4 ? frame + 24 : Math.min(23, frame)
  return ['tap', view + (kind === 'right' ? 13 : 0), column]
}
export function reachFrame(view, phase) {
  const frame = Math.round(7 * phase)
  return ['tap', view + (frame >= 4 ? 13 : 0), 28 + (frame % 4)]
}

// A wheel impulse turns the paper blades. Integrate exponential friction
// over elapsed time so a flick coasts the same distance at every refresh rate.
export class Pinwheel {
  angle = 0
  speed = 0
  push(reverse, strength = 720) {
    const sign = reverse ? -1 : 1
    this.speed = sign * Math.min(1080, Math.max(0, this.speed * sign) + strength)
  }
  step(dt) {
    const next = this.speed * Math.exp(-3.15 * dt)
    this.angle = (this.angle + (this.speed - next) / 3.15) % 360
    this.speed = Math.abs(next) < 2 ? 0 : next
  }
}

// Mirror RollClock in Sources/Gait.swift. Wheel packets accelerate a
// continuous turn. After a pause a Hermite curve lands on the next full turn.
export class RollClock {
  turns = 0
  speed = 0
  boost = 0
  active = false
  displacement = 0
  get slide() {
    return this.active ? 15 * this.displacement * this.low : 0
  }
  move(delta) {
    this.displacement = Math.max(-1, Math.min(1, this.displacement + delta * 1.85))
  }
  get low() {
    if (!this.active) return 0
    const left = this.landing ? this.until + this.landing.duration * 1000 - this.last : Infinity
    const u = Math.min(1, Math.max(0, Math.min(this.last - this.loweredAt, left) / 120))
    return u * u * (3 - 2 * u)
  }
  get phase() {
    return this.turns - Math.floor(this.turns)
  }
  push(delta, now) {
    this.advance(now)
    const direction = Math.sign(delta)
    if (!this.active) {
      this.displacement = 0
      this.loweredAt = this.began = now
      this.turns = 0
      this.speed = 1.35 * direction
    } else if (this.landing) {
      this.loweredAt = now - Math.min(120, this.until + this.landing.duration * 1000 - now)
    }
    if (direction !== this.direction) this.boost = 0
    this.direction = direction
    this.boost = Math.min(1.35, this.boost + Math.abs(delta) / 96)
    this.last = now
    this.until = Math.max(now + 115, this.began + 125)
    this.active = true
    this.landing = null
  }
  advance(now) {
    if (!this.active || now <= this.last) return
    const limit = Math.min(now, this.until)
    while (this.last < limit) {
      const next = Math.min(limit, this.last + 1000 / 120)
      const dt = (next - this.last) / 1000
      const target = this.direction * (1.35 + this.boost)
      const old = this.speed
      this.speed += (target - old) * (1 - Math.exp(-dt / 0.039))
      const push = Math.min(1, Math.max(0, ((this.last + next) / 2 - this.began - 65) / 55))
      const delta = dt * (old + this.speed) * 0.5 * push * push * (3 - 2 * push)
      this.turns += delta
      this.move(delta)
      this.boost *= Math.exp(-dt / 0.115)
      this.last = next
    }
    if (now < this.until) return
    if (!this.landing) {
      const end = this.direction > 0 ? Math.ceil(this.turns) : Math.floor(this.turns)
      const gap = Math.abs(end - this.turns)
      const duration = Math.max(0.12, Math.min(0.48, (1.55 * gap) / Math.max(1, Math.abs(this.speed))))
      const speed = this.direction * Math.min(Math.abs(this.speed), (2.8 * gap) / duration)
      this.landing = { end, duration, origin: this.turns, speed }
    }
    this.last = now
    const { end, duration, origin, speed } = this.landing
    const elapsed = (now - this.until) / 1000
    if (elapsed >= duration) {
      this.turns = end
      this.speed = 0
      this.active = false
      return
    }
    const u = elapsed / duration,
      gap = end - origin
    const previous = this.turns
    this.turns = origin + gap * u * u * (3 - 2 * u) + speed * duration * u * (1 - u) * (1 - u)
    this.move(this.turns - previous)
    this.speed = (6 * gap * u * (1 - u)) / duration + speed * (1 - u) * (1 - 3 * u)
  }
}
