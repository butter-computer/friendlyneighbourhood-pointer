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
