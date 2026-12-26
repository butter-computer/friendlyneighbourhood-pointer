import { RollClock } from './gestures.js?v=pets3'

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

export const demos = [
  ['Drag', 1100, 0],
  ['Type', 480, 5],
  ['Roll', 1700, 7],
  ['Nap', 3000, 8],
  ['Hearts', 1550, 14],
  ['Wave', 1350, 12],
]

export function gallery(pets, reduced) {
  const sheets = new Map()
  const tempo = new TypingTempo()
  const roll = new RollClock()
  const modes = document.querySelector('.modes')
  const hint = document.querySelector('.hint span:last-child')
  let hover,
    hoverAt,
    lastRoll = -Infinity
  const cards = [...document.querySelectorAll('.pet')]
  const controls = [...document.querySelectorAll('[data-demo]')]
  const cat = document.querySelector('[data-photo="soot"] img')
  let action = 0,
    visible = false,
    timer,
    raf,
    start = 0
  function draw(canvas, id, row, frame) {
    if (!sheets.has(id)) {
      const image = new Image()
      image.decoding = 'async'
      image.src = './assets/pals/' + id + '-demo.webp?v=pets3'
      sheets.set(id, image)
      image
        .decode()
        .then(schedule)
        .catch(() => {
          document.querySelector('#notice').textContent =
            'Could not load the ' + pets.find((p) => p.id === id).name + ' preview.'
        })
    }
    const sheet = sheets.get(id)
    if (!sheet.complete || !sheet.naturalWidth) return
    const cell = row * 32 + frame
    if (canvas.dataset.cell === String(cell)) return
    const g = canvas.getContext('2d')
    g.clearRect(0, 0, 180, 180)
    g.drawImage(sheet, (cell % 16) * 180, Math.floor(cell / 16) * 180, 180, 180, 0, 0, 180, 180)
    canvas.dataset.cell = cell
  }
  function schedule() {
    clearTimeout(timer)
    if (!raf && !document.hidden) raf = requestAnimationFrame(render)
  }
  function render(t) {
    raf = 0
    const typing = reduced.matches ? null : tempo.frame(Math.max(t, tempo.last))
    let playing = false
    if (visible) {
      if (roll.active) roll.advance(t)
      const [, duration, still] = demos[action]
      const elapsed = Math.max(0, t - start)
      const phase = (elapsed % duration) / duration
      const cycle = action === 2 ? phase * phase * (3 - 2 * phase) : phase
      const frame = reduced.matches
        ? still
        : action === 1 && typing !== null
          ? typing
          : Math.floor(cycle * 32)
      const wheel = action === 2 && (roll.active || t - lastRoll < 950)
      if (wheel) start = t
      const live = wheel ? Math.floor(roll.phase * 32) : frame
      for (const button of cards) {
        const petting =
          button === hover &&
          !reduced.matches &&
          !wheel &&
          action !== 1 &&
          t - hoverAt > 600 &&
          t - hoverAt < 1900
        draw(
          button.querySelector('canvas'),
          button.dataset.id,
          petting ? 4 : action,
          petting ? Math.floor(((t - hoverAt - 600) * 32) / 1300) : live,
        )
      }
      playing = true
    } else {
      // A newly chosen pal takes the rolling slot on the wordmark.
      const extra = document.querySelector('.photo canvas')
      if (extra) {
        const u = (t % 2100) / 2100
        draw(
          extra,
          extra.closest('.photo').dataset.photo,
          2,
          reduced.matches ? 0 : Math.floor(32 * u * u * (3 - 2 * u)),
        )
        playing = true
      }
      if (typing !== null) {
        // The opening pair of strokes in the 64-frame cat loop.
        const frame = typing === 0 ? 0 : 1 + Math.floor(typing / 3.2)
        cat.style.animation = 'none'
        cat.style.transform =
          'translate(' + -(frame % 8) * 12.5 + '%, ' + -Math.floor(frame / 8) * 12.5 + '%)'
        playing = true
      } else {
        cat.style.removeProperty('animation')
        cat.style.removeProperty('transform')
      }
    }
    if (playing && !reduced.matches) timer = setTimeout(schedule, 16)
  }
  function slide() {
    const control = controls[action]
    modes.style.setProperty('--left', control.offsetLeft + 'px')
    modes.style.setProperty('--width', control.offsetWidth + 'px')
  }
  new ResizeObserver(slide).observe(modes)
  for (const card of cards) {
    card.onpointerenter = (e) => {
      if (e.pointerType === 'touch') return
      hover = card
      hoverAt = performance.now()
    }
    card.onpointerleave = () => {
      hover = null
    }
  }
  function activate(index) {
    hover = null
    if (index !== action && !reduced.matches) {
      for (const card of cards) {
        card.querySelector('canvas').animate(
          [
            { opacity: 0.35, scale: 0.93 },
            { opacity: 1, scale: 1 },
          ],
          { duration: 220, easing: 'cubic-bezier(.2,.75,.3,1)' },
        )
      }
    }
    action = index
    start = performance.now()
    slide()
    hint.textContent = [
      'Type to set the pace',
      'Type or tap to set the pace',
      'Scroll to roll',
      'Hover for hearts',
      'Draw a circle in the playground',
      'Middle-click in the playground',
    ][index]
    controls.forEach((control, i) => control.setAttribute('aria-pressed', String(i === index)))
    document.querySelector('.pets').dataset.action = demos[index][0]
    schedule()
  }
  controls.forEach(
    (control, i) =>
      (control.onclick = () => {
        if (i === 1 && action === 1) tempo.strike(performance.now())
        activate(i)
      }),
  )
  document.addEventListener(
    'wheel',
    (e) => {
      if (
        !visible ||
        action !== 2 ||
        reduced.matches ||
        e.ctrlKey ||
        !e.deltaY ||
        document.querySelector('dialog[open]')
      )
        return
      lastRoll = performance.now()
      roll.push(e.deltaY * (e.deltaMode ? 36 : 1), lastRoll)
      schedule()
    },
    { passive: true },
  )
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
    if (visible && action !== 1) activate(1)
    schedule()
  })
  document.addEventListener('visibilitychange', schedule)
  reduced.addEventListener('change', schedule)
  return (show) => {
    visible = show
    if (show) activate(0)
    else schedule()
  }
}
