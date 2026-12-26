// Use native poses exported by Scripts/web-pals.sh. Only the selected pal
// needs a decoded motion atlas. The picker is a separate small image.
export function playground(arena) {
  const pal = arena.querySelector('.pal'),
    canvas = pal.firstElementChild
  const dot = arena.querySelector('.dot'),
    ctx = canvas.getContext('2d')
  const size = document.querySelector('#size'),
    pause = document.querySelector('#pause')
  const mode = document.querySelector('#mode'),
    sparks = document.querySelector('#sparks')
  const reduced = matchMedia('(prefers-reduced-motion: reduce)')
  pause.checked = reduced.matches
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v))
  const distance = (a, b) => Math.hypot(a.x - b.x, a.y - b.y)
  const center = () => ({ x: w / 2, y: h * restY })
  const restY = parseFloat(getComputedStyle(arena).getPropertyValue('--resting-y')) / 100
  const now = () => performance.now()
  let w = 0,
    h = 0,
    s = 1,
    position,
    target,
    idle,
    motion,
    gestures,
    loadMotion,
    token = 0,
    inside = false
  let down,
    action,
    trail = [],
    lastInput = now(),
    lastFrame = 0,
    timer,
    animation
  let speed = 0,
    yaw = 0.42,
    phase = 0,
    stamp = '',
    pointer,
    mirror = false
  let lastPointer,
    heading,
    running = false,
    offset = 0
  const dock = arena.parentElement.querySelector('.dock')
  const toys = [...arena.querySelectorAll('.toy')]
  function schedule(delay = 0) {
    clearTimeout(timer)
    if (document.hidden || animation) return
    if (delay) timer = setTimeout(() => schedule(), delay)
    else animation = requestAnimationFrame(render)
  }
  function show(kind, duration) {
    action = {
      kind,
      at: now(),
      duration: duration || { roll: 590, love: 1350, drag: 1150, stretch: 1400, both: 500 }[kind] || 400,
    }
    lastInput = now()
    schedule()
  }
  function place(item, x, y, r = item.offsetWidth / 2) {
    item.style.left = (clamp(x, r, w - r) / w) * 100 + '%'
    item.style.top = (clamp(y, r, h - r) / h) * 100 + '%'
  }
  function reset() {
    for (const item of toys) {
      item.removeAttribute('style')
      item.classList.remove('held')
    }
    lastPointer = heading = null
    offset = 0
    phase = 0
    running = false
    inside = false
    down = pointer = action = null
    arena.classList.remove('active')
    position = target = center()
    trail = []
    lastInput = now()
    speed = 0
    mirror = false
    yaw = 0.42
    schedule()
  }
  function resize() {
    w = arena.clientWidth
    h = arena.clientHeight
    s = (Math.min(w / 210, h / 151) * Number(size.value)) / 72
    pal.style.width = 114 * s + 'px'
    if (!inside) position = target = center()
    schedule()
  }
  function select(id) {
    const version = ++token
    const load = (suffix, assign) => {
      const image = new Image()
      image.decoding = 'async'
      image.onload = () => {
        if (version === token) {
          assign(image)
          stamp = ''
          schedule()
        }
      }
      image.onerror = () => {
        if (version === token) document.querySelector('#notice').textContent = 'Could not load animation'
      }
      image.src = './assets/pals/' + id + suffix + '.webp'
    }
    idle = motion = gestures = null
    load('-idle', (image) => {
      idle = image
    })
    loadMotion = () => {
      load('', (image) => {
        motion = image
      })
      load('-actions', (image) => {
        gestures = image
      })
      loadMotion = null
    }
    if (!pause.checked) loadMotion()
    reset()
  }
  function draw(image, columns, row, frame, flip) {
    if (!image) return
    const key = [image === idle, row, frame, flip].join()
    if (key === stamp) return
    stamp = key
    const cell = image.width / columns
    ctx.setTransform(flip ? -1 : 1, 0, 0, 1, flip ? 512 : 0, 0)
    ctx.clearRect(0, 0, 512, 512)
    const wide = (row >= 9 && row <= 11) || row === 20 || row === 21
    const side = image === idle ? 384 : (384 * (wide ? 152 : 124)) / 114
    if (image === gestures) row -= 14
    ctx.drawImage(
      image,
      frame * cell,
      row * cell,
      cell,
      cell,
      (512 - side) / 2,
      (512 - side) / 2,
      side,
      side,
    )
  }
  function render(t) {
    animation = 0
    arena.classList.toggle('paused', pause.checked || !gestures)
    const dt = clamp((t - lastFrame) / 1000, 0.001, 0.05)
    lastFrame = t
    if (action && t - action.at >= action.duration) action = null
    const dx = target.x - position.x,
      dy = target.y - position.y
    const moving = Math.hypot(dx, dy)
    const follow = pause.checked || inside ? 1 : 1 - Math.exp(-dt * 10)
    position = { x: position.x + dx * follow, y: position.y + dy * follow }
    if (moving < 0.2) position = target
    const stride = (moving * follow) / s
    speed += (Math.min(600, stride / dt) - speed) * (1 - Math.exp(-dt * 16))
    // Only input deltas steer the pal. Reversing its sprite must never
    // change the next heading or move the hit point back and forth.
    if (stride > 0.04 && !action) {
      const direction = inside ? heading : Math.atan2(dx * 0.72, dy)
      if (direction != null) {
        const turn = Math.atan2(Math.sin(direction - yaw), Math.cos(direction - yaw))
        yaw += turn * (1 - Math.exp(-dt * 21))
        if (Math.abs(Math.sin(yaw)) > 0.1) mirror = Math.sin(yaw) < 0
      }
    }
    if (t - lastInput > 440 && !inside && !action) {
      mirror = false
      yaw = 0.42
    }
    running = speed > (running ? 155 : 205)
    phase = (phase + Math.min(dt * 4.2, stride / (running ? 72 : 40))) % 1
    const walk = speed > 11 && t - lastInput < 800 && !pause.checked
    let row,
      frame,
      flip = mirror
    if (down?.drag || action?.kind === 'drag') {
      row = down?.toy && down.toy.dataset.toy !== 'yarn' ? 24 : 17
      frame = Math.floor(phase * 12)
      if (action?.toy && action.toy !== 'yarn') row = 24
      if (!down?.drag) frame = Math.floor(t / 50) % 12
    } else if (action) {
      const k = action.kind,
        progress = clamp((t - action.at) / action.duration, 0, 0.999)
      const reverse = k === 'roll' && action.reverse
      const frames = k === 'roll' || k === 'love' ? 24 : 12
      const index = Math.floor((reverse ? 1 - progress : progress) * (frames - 0.001))
      row =
        ({ left: 14, right: 15, both: 16, roll: 18, love: 20, stretch: 23 }[k] ?? 14) +
        Math.floor(index / 12)
      frame = index % 12
    } else if (walk) {
      row = (running ? 7 : 0) + Math.round((Math.acos(Math.cos(yaw)) / Math.PI) * 6)
      frame = Math.floor(phase * 12)
    } else if (!inside && (t - lastInput) % 23000 > 16600) {
      const rest = (t - lastInput) % 23000
      row = rest < 18000 ? 23 : 22
      frame = rest < 18000 ? Math.floor(((rest - 16600) * 12) / 1400) : Math.floor(t / 220) % 12
    }
    const sheet = row >= 14 ? gestures : motion
    if (row !== undefined && sheet && !pause.checked) draw(sheet, 12, row, frame, flip)
    else {
      const i = pause.checked ? 3 : Math.floor(t / 185) % 16
      draw(idle, 4, Math.floor(i / 4), i % 4, flip)
    }
    // The paw offset follows turns independently of the pointer path.
    // Keep it out of the stride calculation so it can't create extra steps.
    const contact = (row === 17 ? 16 : 6) * (mirror ? -1 : 1)
    const desired = inside ? contact : 0
    offset += (desired - offset) * (pause.checked ? 1 : 1 - Math.exp(-dt * 28))
    if (Math.abs(desired - offset) < 0.05) offset = desired
    const pad = Math.min(42 * s, w * 0.22, h * 0.28)
    const x = clamp(position.x - offset * s, pad, w - pad)
    pal.style.transform = `translate3d(${x}px,${position.y}px,0) translate(-50%,-50%)`
    if (trail.length && t - lastInput > 120) {
      if (trail.length > 8 && !down && !action) {
        let area = 0,
          length = 0
        for (let i = 0; i < trail.length; i++) {
          const a = trail[i],
            b = trail[(i + 1) % trail.length]
          area += a.x * b.y - a.y * b.x
          length += distance(a, b)
        }
        if (
          length > 96 &&
          distance(trail[0], trail.at(-1)) < length * 0.22 &&
          Math.abs(area) * 2 * Math.PI > length * length * 0.55
        )
          show('love')
      }
      trail = []
    }
    if (!pause.checked || moving > 0.2)
      schedule(action || walk || moving > 0.2 || offset !== desired || trail.length ? 0 : 140)
  }
  function point(e) {
    const box = arena.getBoundingClientRect()
    return { x: e.clientX - box.left, y: e.clientY - box.top }
  }
  function move(pt) {
    if (lastPointer && distance(pt, lastPointer) > 0.75) {
      heading = Math.atan2((pt.x - lastPointer.x) * 0.72, pt.y - lastPointer.y)
    }
    lastPointer = pt
    inside = true
    lastInput = now()
    arena.classList.add('active')
    dot.style.transform = `translate(${pt.x}px,${pt.y}px)`
    const pad = Math.min(42 * s, w * 0.22, h * 0.28)
    target = { x: clamp(pt.x, 0, w), y: clamp(pt.y - 30 * s, pad, h - pad) }
    schedule()
  }
  function pointerMove(e) {
    if (pointer != null && pointer !== e.pointerId) return
    const pt = point(e)
    if (down && (down.drag || distance(pt, down) > 4)) {
      down.drag = true
      action = null
      if (down.toy) {
        place(down.toy, pt.x, pt.y, down.radius)
        down.toy.classList.add('held')
      }
    } else if (!down && (!trail.length || distance(pt, trail.at(-1)) > 5)) {
      trail.push({ ...pt, time: now() })
      while (trail.length > 120 || now() - trail[0].time > 2200) trail.shift()
    }
    move(pt)
  }
  function leave() {
    if (down) return
    inside = false
    lastPointer = heading = null
    arena.classList.remove('active')
    trail = []
    lastInput = now()
    target = center()
    schedule()
  }
  function release(e) {
    if (e.pointerId !== pointer) return
    if (down?.toy) {
      const toy = down.toy
      toy.classList.remove('held')
      // Preserve a handle to pick the toy up again after a drop on the dock.
      const box = arena.getBoundingClientRect(),
        bar = dock.getBoundingClientRect()
      const x = toy.offsetLeft,
        y = toy.offsetTop,
        r = down.radius
      if (down.drag && Math.abs(x - w / 2) < bar.width / 2 + r && y + r > bar.top - box.top)
        place(toy, x, bar.top - box.top - r - 5, r)
    }
    down = pointer = null
    if (e.pointerType === 'touch' || !arena.matches(':hover')) leave()
    schedule()
  }
  arena.addEventListener('pointermove', pointerMove)
  arena.addEventListener('pointerleave', leave)
  arena.addEventListener('pointerdown', (e) => {
    if (!e.isPrimary || down) return
    e.preventDefault()
    pointer = e.pointerId
    arena.setPointerCapture(pointer)
    const pt = point(e)
    const toy = e.target.closest('.toy')
    down = { ...pt, toy, radius: toy?.offsetWidth / 2 }
    trail = []
    move(pt)
    show(['left', 'both', 'right'][e.button] || 'left')
    if (sparks.checked && !pause.checked) {
      const hit = document.createElement('i')
      hit.className = 'hit'
      hit.style.left = pt.x + 'px'
      hit.style.top = pt.y + 'px'
      arena.append(hit)
      setTimeout(() => hit.remove(), 390)
    }
  })
  for (const event of ['pointerup', 'pointercancel', 'lostpointercapture'])
    arena.addEventListener(event, release)
  arena.addEventListener('contextmenu', (e) => e.preventDefault())
  arena.addEventListener(
    'wheel',
    (e) => {
      if (e.ctrlKey || !e.deltaY || pause.checked) return
      if (document.documentElement.scrollHeight <= innerHeight) e.preventDefault()
      if (action?.kind !== 'roll' || now() - action.at > 530) {
        show('roll')
        action.reverse = e.deltaY < 0
      }
    },
    { passive: false },
  )
  arena.addEventListener('keydown', (e) => {
    const v = { ArrowUp: [0, -1], ArrowDown: [0, 1], ArrowLeft: [-1, 0], ArrowRight: [1, 0] }[e.key]
    if (v) {
      e.preventDefault()
      const item = e.target.closest('.toy')
      const at = item ? { x: item.offsetLeft, y: item.offsetTop } : (lastPointer ?? center())
      const pt = { x: clamp(at.x + v[0] * 18, 0, w), y: clamp(at.y + v[1] * 18, 0, h) }
      if (item) {
        place(item, pt.x, pt.y)
        show('drag', 250)
        action.toy = item.dataset.toy
      }
      move(pt)
    }
    if ([' ', 'Enter', 'h', 'r'].includes(e.key)) {
      e.preventDefault()
      show(e.key === 'h' ? 'love' : e.key === 'r' ? 'roll' : 'left')
    }
    if (e.key === 'Escape') leave()
  })
  arena.addEventListener('focusout', leave)
  size.oninput = resize
  mode.onchange = () => (arena.dataset.mode = mode.value)
  pause.onchange = () => {
    if (!pause.checked) loadMotion?.()
    schedule()
  }
  reduced.onchange = () => {
    pause.checked = reduced.matches
    pause.onchange()
  }
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden) schedule()
  })
  new ResizeObserver(resize).observe(arena)
  resize()
  return { show, select, reset }
}
