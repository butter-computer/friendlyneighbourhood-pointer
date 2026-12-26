import { Motion, clamp, damp, loop } from './motion.js'
import { RollClock, Pinwheel, tapDuration, tapFrame, reachFrame } from './gestures.js?v=pets3'

// [first row, frame count, duration in ms, extent in model points]
const rest = {
  idle: [0, 48, 3000, 136],
  sit: [3, 32, 3000, 136],
  lie: [5, 32, 1600, 136],
  sleep: [7, 32, 3000, 136],
  stretch: [9, 32, 1420, 136],
  love: [11, 48, 1300, 164],
  gentle: [14, 32, 1300, 136],
  dizzy: [16, 48, 1900, 164],
}
const root = document.documentElement
const time = () => performance.now()
const point = (e) => ({ x: e.clientX, y: e.clientY })
const distance = (a, b) => Math.hypot(a.x - b.x, a.y - b.y)
const interactive = 'a,button:not(.toy),blockquote,dialog'

export function playground(arena, switchPhoto) {
  const $ = (s) => document.querySelector(s)
  const dialog = $('dialog'),
    canvas = $('.pal'),
    ctx = canvas.getContext('2d')
  const rotor = $('.rotor')
  const wheel = new Pinwheel()
  const reduced = matchMedia('(prefers-reduced-motion: reduce)')
  let reach = 0
  let pal,
    files,
    stamp = '',
    motion = new Motion()
  let w,
    h,
    pageH,
    center,
    target,
    previous,
    last = 0,
    lastInput = time()
  let down,
    action,
    hovering = false,
    onPortrait = false,
    fit = 1,
    active = false
  let trail = [],
    nextShake = 0,
    raf = 0,
    timer,
    offsetX = 0,
    offsetY = 0,
    anchored = false
  function schedule(ms = 0) {
    clearTimeout(timer)
    if (raf || document.hidden) return
    if (ms) timer = setTimeout(() => schedule(), ms)
    else raf = requestAnimationFrame(render)
  }
  function resize() {
    w = root.clientWidth
    h = innerHeight
    pageH = arena.clientHeight
    center = { x: w / 2, y: pageH / 2 - scrollY }
    if (!active) target = previous = center
    schedule()
  }

  // Ignore stale decodes when the pal changes quickly. Keep only the
  // selected pal's sheets, and just its resting poses in reduced motion.
  function prepare(id, key) {
    const image = new Image()
    image.decoding = 'async'
    const version = '?v=pets3'
    image.src = `./assets/pals/${id}-${key}.webp${version}`
    return image
  }
  function load(key, prepared) {
    if (key in files) return
    const group = files
    const image = prepared || prepare(pal.id, key)
    group[key] = null
    image
      .decode()
      .then(() => {
        if (group !== files) return
        group[key] = image
        stamp = ''
        schedule()
      })
      .catch(() => {
        if (group === files)
          $('#notice').textContent = 'Animation unavailable. Try selecting this pal again.'
      })
  }
  function loadMotion() {
    if (!reduced.matches) for (const key of ['walk', 'tap', 'grip', 'run', 'roll']) load(key)
  }
  // Use the visible portrait until the new pal's full sheet is decoded,
  // so a fast drop never leaves the old pal holding its file.
  const portraits = new Image()
  portraits.src = './assets/pals/picker.webp?v=pets3'
  let pendingPhoto
  function select(member, index) {
    if (pal === member) return
    anchored = false
    reach = 0
    pal = member
    if (portraits.naturalWidth) {
      const cell = portraits.naturalHeight
      const span = (canvas.width * 103) / 164,
        edge = (canvas.width - span) / 2
      ctx.resetTransform()
      ctx.clearRect(0, 0, canvas.width, canvas.height)
      ctx.drawImage(portraits, index * cell, 0, cell, cell, edge, edge, span, span)
    }
    files = {}
    action = null
    trail = []
    lastInput = time()
    if (active && !reduced.matches) {
      canvas.classList.remove('change')
      requestAnimationFrame(() => canvas.classList.add('change'))
    }
    load('rest', pendingPhoto?.id === member.id ? pendingPhoto.image : null)
    pendingPhoto = null
    loadMotion()
  }
  function draw(key, row, frame, extent, flip) {
    if (!files[key]) {
      key = 'rest'
      row = 0
      frame = 3
      extent = 136
    }
    const image = files[key]
    if (!image) return
    const id = key + ':' + row + ':' + frame + ':' + flip
    if (stamp === id) return
    stamp = id
    const side = image.naturalWidth / (key === 'rest' ? 16 : 32)
    // Keep the canvas small while tracking. Drawing a crop never resizes it.
    const size = canvas.width,
      span = (extent * size) / 164,
      edge = (size - span) / 2
    ctx.setTransform(flip ? -1 : 1, 0, 0, 1, flip ? size : 0, 0)
    ctx.clearRect(0, 0, size, size)
    ctx.drawImage(image, frame * side, row * side, side, side, edge, edge, span, span)
  }
  function show(kind, reverse = false, delta = 24) {
    const t = time()
    if (arena.hidden || reduced.matches) return
    if (!active) {
      const slot = $('.photo[aria-pressed=true]').getBoundingClientRect()
      track({ x: slot.right + 10, y: slot.top + slot.height * 0.6 }, false)
    }
    if (kind === 'roll') {
      const ongoing = action?.kind === 'roll'
      wheel.push(reverse, ongoing ? Math.min(180, delta * 2) : 720)
      const roll = ongoing ? action.roll : new RollClock()
      roll.push(reverse ? -delta : delta, t)
      action = { kind, start: t, duration: Infinity, roll }
    } else
      action = {
        kind,
        start: t,
        duration: tapDuration[kind] ?? rest[kind][2],
        extended: reach >= 0.5,
      }
    lastInput = t
    trail = []
    if (tapDuration[kind]) motion.lock()
    schedule()
  }
  function render(t) {
    raf = 0
    if (document.hidden) return
    const dt = clamp((t - last) / 1000, 0.001, 0.05)
    last = t
    if (wheel.speed) {
      wheel.step(dt)
      rotor.setAttribute('transform', 'rotate(' + wheel.angle + ')')
    }
    // Let the cursor fade in place when it leaves the viewport.
    if (!active) {
      if (wheel.speed && !reduced.matches) schedule()
      return
    }
    if (action?.roll) {
      action.roll.advance(t)
      if (!action.roll.active) action = null
    } else if (action && t - action.start >= action.duration) action = null
    if (trail.length && t - lastInput >= 120) {
      if (!action && !down && loop(trail)) show('love')
      trail = []
    }
    const dx = target.x - previous.x,
      dy = target.y - previous.y
    previous = target
    const dist = Math.hypot(dx, dy)
    const drag = down?.drag
    const ball = drag && (!down?.toy || down.toy.dataset.toy === 'ball')
    if (drag && down?.toy) down.toy.classList.toggle('carrying', !reduced.matches && !!files.grip)
    const held = down && !drag && t - down.t > 350
    const still = t - lastInput
    const compact = pal.id === 'puddle'
    const lock = !!((down && !drag) || (action && !drag))
    // Let a hover finish the current turn without steering back to rest
    // under a paw that is still planted on a control.
    const home = hovering || reach > 0 ? motion.heading : target.x < 64 ? -0.52 : 0.52
    motion.step(dt, dx, dy, home, lock, compact)
    const flip = motion.mirror
    const fraction = motion.angle
    const view = Math.round(fraction * 12)
    const walking = motion.walking && !reduced.matches
    const u = action ? clamp((t - action.start) / action.duration, 0, 0.999) : 0
    let reaction = action?.kind
    const tapping = !!tapDuration[reaction]
    // On the desktop a hover reaches gently. A press uses the faster
    // 15/s extension and stays planted through the impact and recovery.
    if (reduced.matches) reach = 0
    else if (drag || held) reach = 1
    else if (tapping) reach = action.extended ? 1 : clamp((t - action.start) * 0.015, 0, 1)
    else reach = clamp(reach + dt * (hovering && !action ? 7.8 : action ? -14 : -6.6), 0, 1)
    if (reduced.matches) reaction = 'idle'
    else if (drag) {
      draw('grip', view + 13, (ball ? 16 : 0) + Math.floor(motion.phase * 16), 144, flip)
      reaction = null
    } else if (reaction === 'roll') {
      const frame = Math.min(63, Math.floor(action.roll.phase * 64))
      draw('roll', Math.round(action.roll.low * 7) * 2 + Math.floor(frame / 32), frame % 32, 144, false)
      reaction = null
    } else if (held) {
      draw('grip', view, t - down.t < 500 ? 30 : 31, 144, flip)
      reaction = null
    } else if (tapping) {
      draw(...tapFrame(reaction, t - action.start, view, action.extended), 144, flip)
      reaction = null
    } else if (!action && !walking && reach > 0) {
      draw(...reachFrame(view, reach), 144, flip)
    } else if (!action) {
      if (walking) {
        const run = motion.blend >= 0.5 && files.run
        draw(
          run ? 'run' : 'walk',
          Math.round(fraction * 18),
          Math.floor(32 * motion.phase),
          run ? 152 : 132,
          flip,
        )
      } else if (motion.turning || Math.abs(Math.cos(motion.yaw) - Math.cos(0.52)) > 0.06) {
        draw('walk', 19, Math.round(fraction * 18), 132, flip)
      } else if (still > 15000) reaction = 'sleep'
      else if (still > 9000) reaction = 'lie'
      else if (still > 6500 && still < 7920) reaction = 'stretch'
      else if (still > 4000) reaction = 'sit'
      else reaction = 'idle'
    }
    if (reaction) {
      const [row, frames, duration, extent] = rest[reaction]
      let progress = action ? u : (t % duration) / duration
      if (reduced.matches) progress = 0.14
      else if (reaction === 'lie') progress = clamp((still - 9000) / duration, 0, 0.999)
      else if (reaction === 'stretch') progress = (still - 6500) / duration
      const frame = Math.min(frames - 1, Math.floor(progress * frames))
      draw('rest', row + Math.floor(frame / 16), frame % 16, extent, flip)
    }

    // The cursor is drawn by the OS. Aim the projected contact at that same
    // point. A turn can spend only part of the actual pointer displacement
    // on moving the torso, so coming to rest never produces a sideways slide.
    const goal = onPortrait ? 0.44 : hovering ? 0.72 : 1
    fit = reduced.matches || !anchored ? goal : damp(fit, goal, goal < fit ? 21 : 14, dt)
    if (Math.abs(fit - goal) < 0.002) fit = goal
    const scale = fit
    const joint = ball ? 2 : 0
    const sample = clamp(fraction * 12, 0, 12)
    const a = pal.paws[Math.floor(sample)],
      b = pal.paws[Math.ceil(sample)]
    const axis = (i) => a[i] + (b[i] - a[i]) * (sample % 1)
    const x = (flip ? -1 : 1) * axis(joint),
      y = axis(joint + 1)
    const shift = scale * Math.hypot(x - offsetX, y - offsetY)
    const correction =
      anchored && !drag
        ? Math.min(
            1,
            Math.max(
              (0.52 * dist) / Math.max(0.001, shift),
              motion.turning && !walking && !lock ? 1 - Math.exp(-dt * 18) : 0,
            ),
          )
        : 1
    offsetX += (x - offsetX) * correction
    offsetY += (y - offsetY) * correction
    anchored = true
    // Bank underneath the top edge, like the desktop overlay at the menu bar.
    const upper = clamp((92 - target.y / scale) / 88, 0, 1)
    const angleOffset =
      (2.64 + 0.5 * clamp((80 - (w - target.x) / scale) / 70, 0, 1)) * upper * upper * (3 - 2 * upper)
    const c = Math.cos(angleOffset),
      s = Math.sin(angleOffset)
    const slide = reduced.matches || drag ? 0 : action?.roll?.slide ?? 0
    const cx = target.x - scale * ((offsetX - slide) * c - offsetY * s)
    const cy = target.y - scale * (offsetY * c + (offsetX - slide) * s)
    const half = canvas.width / 2
    canvas.style.transform = `translate3d(${cx - half}px,${cy - half}px,0) rotate(${angleOffset}rad) scale(${(164 * scale) / canvas.width})`
    if (!reduced.matches) {
      const hot =
        wheel.speed ||
        (reach > 0 && reach < 1) ||
        action ||
        walking ||
        (still > 6500 && still < 7920) ||
        motion.turning ||
        trail.length ||
        fit !== goal ||
        motion.still < 0.15 ||
        (down && !held && !drag)
      schedule(hot ? 0 : motion.still < 1.1 ? 30 : 60)
    }
  }
  // A short, bounded stroke history is sufficient for shakes and loops.
  function record(p, t) {
    if (down || t < nextShake || reduced.matches) return
    if (trail.length && distance(trail.at(-1), p) < 2.25) return
    trail.push({ ...p, t })
    while (trail.length > 180 || t - trail[0].t > 2200) trail.shift()
    if (action || trail.length < 5) return
    let pivot = p,
      ux = 0,
      uy = 0,
      length = 0,
      changes = 0
    for (let i = trail.length - 2; i >= 0 && t - trail[i].t < 560; i--) {
      const q = trail[i],
        dx = q.x - pivot.x,
        dy = q.y - pivot.y,
        d = Math.hypot(dx, dy)
      if (d < 12) continue
      if (dx * ux + dy * uy < -0.65 * d) changes++
      ux = dx / d
      uy = dy / d
      length += d
      pivot = q
    }
    if (changes >= 3 && length > 85) {
      show(length > 350 ? 'dizzy' : 'gentle')
      nextShake = t + action.duration + 250
    }
  }
  function track(p, over) {
    if (!active) {
      previous = p
      motion = new Motion()
      anchored = false
      canvas.classList.add('tracking')
    }
    active = true
    target = p
    lastInput = time()
    hovering = over
    schedule()
  }
  function place(el, x, y, r) {
    // Keep the install button and footer reachable even on small screens.
    r = Math.max(r, clamp(w * 0.025, 24, 39))
    const cast = $('.stage').getBoundingClientRect()
    const top = cast.top + scrollY - cast.height * 0.68
    if (
      x > cast.left - r &&
      x < cast.right + r &&
      y > top - r &&
      y < cast.top + scrollY + cast.height * 0.42 + r
    ) {
      y = top - r - 5
    }
    const cta = $('.install .primary').getBoundingClientRect()
    const footer = $('footer').getBoundingClientRect()
    if (x > footer.left - r && x < footer.right + r && y > footer.top + scrollY - r)
      y = footer.top + scrollY - r - 8
    if (
      x > cta.left - r &&
      x < cta.right + r &&
      y > cta.top + scrollY - r &&
      y < cta.bottom + scrollY + r
    ) {
      const side = x < w / 2 ? cta.left - r - 10 : cta.right + r + 10
      if (side >= r && side <= w - r) x = side
      else y = cta.bottom + scrollY + r + 10
    }
    if (!el.classList.contains('placed')) {
      const focused = document.activeElement === el
      arena.append(el)
      if (focused) el.focus({ preventScroll: true })
      el.classList.add('placed')
      if (!$('.objects .toy')) $('.drag').classList.add('empty')
    }
    el.style.left = (clamp(x, r, w - r) / w) * 100 + '%'
    el.style.top = (clamp(y, r, pageH - r) / pageH) * 100 + '%'
  }
  function move(e) {
    if (arena.hidden || dialog.open || !e.isPrimary || (down && down.id !== e.pointerId)) return
    const pt = point(e)
    if (down && (down.drag || distance(pt, down) > 5)) {
      down.drag = true
      action = null
      if (down.toy) {
        const toy = down.toy
        toy.classList.add('held')
        // While decoding the sheet or with motion paused, move the print
        // itself. Otherwise the pal's native grip replaces it in render().
        if (reduced.matches || !files.grip)
          toy.style.transform = `translate3d(${pt.x - down.x}px,${pt.y - down.y}px,0)`
      }
    } else if (!down) {
      if (action && ['gentle', 'dizzy', 'love'].includes(action.kind) && distance(pt, target) > 6)
        action = null
      record(pt, time())
    }
    if (
      !down &&
      action &&
      time() - action.start > 140 &&
      distance(pt, target) > 3 &&
      ['left', 'right', 'both'].includes(action.kind)
    )
      action = null
    onPortrait = !down?.drag && !!e.target.closest('.photo')
    track(pt, !down?.drag && !!e.target.closest(interactive))
  }
  function leave() {
    if (down) return
    canvas.classList.remove('tracking', 'change')
    reach = 0
    active = hovering = onPortrait = anchored = false
    action = null
    trail = []
    motion = new Motion()
    previous = target = center
    schedule()
  }
  function release(e) {
    if (!down || e.pointerId !== down.id) return
    const { toy, drag, r, t } = down
    down = null
    const dropped =
      e.type === 'pointerup' && e.clientX >= 0 && e.clientY >= 0 && e.clientX < w && e.clientY < h
    const petted = dropped && !drag && !toy && time() - t >= 1100 && !reduced.matches
    if (petted) show('love')
    if (dropped && toy?.dataset.photo) switchPhoto(toy)
    if (toy && drag) {
      if (dropped && !toy.dataset.photo) place(toy, e.pageX, e.pageY, r)
      toy.style.transform = ''
      toy.classList.remove('held', 'carrying')
    }
    pendingPhoto = null
    if (petted && e.pointerType === 'touch') {
      const reaction = action
      setTimeout(() => {
        if (action === reaction && !down) leave()
      }, 1260)
    } else if (!dropped || e.pointerType === 'touch') leave()
    else schedule()
  }
  function press(e) {
    if (arena.hidden || dialog.open || !e.isPrimary || down || e.button > 2) return
    const pt = point(e)
    const toy = e.target.closest('.toy')
    const control = e.target.closest(interactive)
    // Only a toy or an empty stretch of page owns a drag. Keep links,
    // dialogs, selection, keyboard focus and form controls native.
    if (!control && e.button === 0) {
      down = { id: e.pointerId, ...pt, t: time(), toy, r: toy?.offsetWidth / 2 }
      if (toy?.dataset.photo) {
        const id = toy.dataset.photo
        const image = prepare(id, 'rest')
        pendingPhoto = { id, image }
        image.decode().catch(() => {})
      }
      e.target.setPointerCapture(e.pointerId)
    }
    onPortrait = !!toy?.dataset.photo
    track(pt, !!control)
    show(['left', 'both', 'right'][e.button])
  }
  document.addEventListener('pointermove', move, { passive: true })
  document.addEventListener('pointerdown', press, { passive: true })
  root.addEventListener('pointerleave', leave)
  for (const event of ['pointerup', 'pointercancel', 'lostpointercapture'])
    document.addEventListener(event, release)
  document.addEventListener('auxclick', (e) => {
    if (e.button === 1 && !e.target.closest(interactive)) e.preventDefault()
  })
  document.addEventListener('contextmenu', (e) => {
    if (!arena.hidden && !e.target.closest(interactive)) e.preventDefault()
  })
  document.addEventListener(
    'wheel',
    (e) => {
      if (
        arena.hidden ||
        dialog.open ||
        e.ctrlKey ||
        !e.deltaY ||
        reduced.matches ||
        down ||
        e.target.closest('dialog')
      )
        return
      show('roll', e.deltaY < 0, Math.abs(e.deltaY) * (e.deltaMode ? 36 : 1))
    },
    { passive: true },
  )
  document.addEventListener('keydown', (e) => {
    if (arena.hidden || e.altKey || e.ctrlKey || e.metaKey || e.target.closest(interactive)) return
    if (e.key === 'Escape' && down) {
      const id = down.id
      release({ pointerId: id, type: 'pointercancel' })
      return
    }
    const item = e.target.closest('.toy')
    if (item?.dataset.photo && !['h', 'r'].includes(e.key)) return
    const v = { ArrowUp: [0, -1], ArrowDown: [0, 1], ArrowLeft: [-1, 0], ArrowRight: [1, 0] }[e.key]
    if (v) {
      e.preventDefault()
      const rect = item?.getBoundingClientRect()
      const at = item ? { x: rect.left + rect.width / 2, y: rect.top + rect.height / 2 } : target
      const pt = { x: clamp(at.x + v[0] * 18, 0, w), y: clamp(at.y + v[1] * 18, 0, h) }
      if (item) place(item, pt.x, pt.y + scrollY, item.offsetWidth / 2)
      track(pt, false)
    } else if ([' ', 'Enter', 'h', 'r'].includes(e.key)) {
      e.preventDefault()
      show(e.key === 'h' ? 'love' : e.key === 'r' ? 'roll' : 'left')
    } else if (e.key === 'Escape') leave()
  })
  $('.scroll').addEventListener('keydown', (e) => {
    if (e.key !== 'ArrowDown' && e.key !== 'ArrowUp') return
    e.preventDefault()
    show('roll', e.key === 'ArrowUp')
  })
  reduced.onchange = () => {
    wheel.speed = 0
    action = null
    trail = []
    loadMotion()
    schedule()
  }
  // Keep the install text clear and resume tracking on the next pointer move.
  new MutationObserver(() => {
    if (dialog.open) leave()
  }).observe(dialog, { attributes: true, attributeFilter: ['open'] })
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) {
      cancelAnimationFrame(raf)
      raf = 0
      clearTimeout(timer)
    } else schedule()
  })
  // Start keyboard movement from the visible center after a touch scroll.
  window.addEventListener(
    'scroll',
    () => {
      if (!active) {
        center.y = pageH / 2 - scrollY
        schedule()
      }
    },
    { passive: true },
  )
  window.addEventListener('blur', () => {
    if (down?.toy) {
      down.toy.classList.remove('held', 'carrying')
      down.toy.style.transform = ''
    }
    pendingPhoto = null
    down = null
    leave()
  })
  window.addEventListener('resize', resize)
  new ResizeObserver(resize).observe(arena)
  resize()
  return { show, select, leave }
}
