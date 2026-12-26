// Only time intervals enter the demo. No characters or input values are stored.
export class TypingTempo {
  last = -Infinity
  gap = 140
  right = false
  strike(now) {
    const elapsed = now - this.last
    this.gap = elapsed > 750 ? 140 : this.gap + (Math.min(380, Math.max(45, elapsed)) - this.gap) * 0.47
    this.right = elapsed <= 750 && !this.right
    this.last = now
  }
  get duration() {
    return Math.min(330, Math.max(95, this.gap * 1.46))
  }
  frame(t) {
    const age = t - this.last
    if (age > 1300) return null
    if (age >= this.duration) return 0
    return (this.right ? 16 : 0) + Math.floor((15 * age) / this.duration)
  }
}

export function followTyping(cat, reduced) {
  const tempo = new TypingTempo()
  let raf = 0
  function render(t) {
    raf = 0
    const typing = reduced.matches ? null : tempo.frame(Math.max(t, tempo.last))
    if (typing === null) {
      cat.style.removeProperty('animation')
      cat.style.removeProperty('transform')
      return
    }
    // The opening pair of strokes in the 64-frame cat loop.
    const frame = typing === 0 ? 0 : 1 + Math.floor(typing / 3.2)
    cat.style.animation = 'none'
    cat.style.transform =
      'translate(' + -(frame % 8) * 12.5 + '%, ' + -Math.floor(frame / 8) * 12.5 + '%)'
    raf = requestAnimationFrame(render)
  }
  document.addEventListener('keydown', (e) => {
    if (
      e.metaKey ||
      e.ctrlKey ||
      e.altKey ||
      e.key.length !== 1 ||
      e.key === ' ' ||
      document.querySelector('dialog[open]') ||
      reduced.matches
    )
      return
    tempo.strike(performance.now())
    if (!raf) raf = requestAnimationFrame(render)
  })
}
