import assert from 'node:assert/strict'
import { readFileSync, statSync } from 'node:fs'
import { RollClock, Pinwheel, tapDuration, tapFrame, reachFrame } from '../../Site/gestures.js'
import { album } from '../../Site/photos.js'
import { Motion, loop } from '../../Site/motion.js'

const assets = new URL('../../Site/assets/pals/', import.meta.url)
const pals = JSON.parse(readFileSync(new URL('pals.json', assets)))
assert.deepEqual(
  pals.map((p) => p.id),
  ['soot', 'dex-133', 'dex-092', 'puddle'],
)
for (const { id, paws } of pals) {
  // A missing row or incorrect cell size would flash another pose mid-loop.
  const sheet = readFileSync(new URL(id + '-perch.webp', assets))
  assert.equal(sheet.toString('ascii', 8, 16), 'WEBPVP8L')
  const size = sheet.readUInt32LE(21)
  assert.equal(1 + (size & 0x3fff), 8 * 256)
  assert.equal(1 + ((size >>> 14) & 0x3fff), 8 * 256)
  assert.equal(paws.length, 13)
  for (const contacts of paws) {
    assert.equal(contacts.length, 4)
    assert.ok(contacts.every((n) => Number.isFinite(n) && Math.abs(n) < 60))
  }
  for (const type of ['walk', 'run', 'grip', 'tap', 'rest', 'roll']) {
    assert.ok(statSync(new URL(id + '-' + type + '.webp', assets)).size > 0)
  }
}
// Every drop consumes one print, leaves the other two alone, and puts
// the previous pal back in the same slot.
const ids = pals.map((p) => p.id)
for (const pattern of [[0], [0, 1, 2], [2, 1, 1, 0, 2]]) {
  const deck = album(ids)
  const seen = new Set([deck.current, ...deck.photos])
  for (let i = 0; i < 100; i++) {
    const old = [...deck.photos],
      slot = pattern[i % pattern.length],
      current = deck.current
    assert.equal(deck.pick(slot), old[slot])
    assert.equal(deck.current, old[slot])
    assert.equal(deck.photos[slot], current)
    assert.equal(new Set([deck.current, ...deck.photos]).size, 4)
    for (const j of [0, 1, 2]) if (j !== slot) assert.equal(deck.photos[j], old[j])
    seen.add(deck.photos[slot])
  }
  assert.equal(seen.size, ids.length)
}
for (const hz of [30, 60, 90, 120, 144]) {
  const dt = 1 / hz
  for (const dir of [-1, 1]) {
    const roll = new RollClock()
    for (let i = 0; i < 3 * hz; i++) {
      const t = (i * 1000) / hz,
        before = roll.turns
      roll.push((dir * 1500) / hz, t)
      if (i > hz) assert.ok((roll.turns - before) * dir * hz > 2.4)
    }
    const before = roll.turns
    roll.push(-dir * 90, 3000)
    roll.advance(3100)
    assert.ok(roll.speed * dir < 0 && Math.abs(roll.turns - before) < 0.25)
    roll.advance(4000)
    assert.ok(!roll.active && roll.phase === 0)
  }
  const wheel = new Pinwheel()
  wheel.push(false)
  for (let i = 0; i < hz; i++) wheel.step(dt)
  assert.ok(Math.abs(wheel.angle - (720 * (1 - Math.exp(-3.15))) / 3.15) < 1e-6)
  wheel.push(true)
  assert.ok(wheel.speed < 0)
  for (let i = 0; i < 3 * hz; i++) wheel.step(dt)
  assert.equal(wheel.speed, 0)
  for (let view = 0; view <= 12; view++) {
    for (const [kind, duration] of Object.entries(tapDuration)) {
      for (let i = 0; i / hz < duration / 1000; i++) {
        const t = (i / hz) * 1000
        const [sheet, row, frame] = tapFrame(kind, t, view, false)
        assert.equal(sheet, kind === 'both' ? 'grip' : 'tap')
        assert.equal(row, view + (kind === 'right' ? 13 : 0))
        assert.equal(frame, Math.floor((t * 60) / 1000))
        assert.equal(tapFrame(kind, t, view, true)[2], kind !== 'both' && frame < 4 ? frame + 24 : frame)
      }
    }
    assert.deepEqual(reachFrame(view, 0), ['tap', view, 28])
    assert.deepEqual(reachFrame(view, 1), ['tap', view + 13, 31])
  }
  const model = new Motion()
  function drive(seconds, x, y = 0, locked = false) {
    for (let i = 0; i < Math.round(seconds * hz); i++) {
      const phase = model.phase
      model.step(dt, x * dt, y * dt, 0.52, locked, false)
      assert.ok((model.phase - phase + 1) % 1 < 4.17 * dt)
      assert.ok(model.angle >= 0 && model.angle <= 1)
    }
  }
  drive(0.5, 2)
  assert.ok(!model.walking)
  drive(1, 80)
  const slow = model.cadence
  assert.ok(model.walking && !model.sprint && !model.mirror)
  drive(1, 185)
  assert.ok(!model.sprint && model.cadence > slow)
  drive(0.03, 550)
  assert.ok(!model.sprint)
  drive(0.45, 550)
  assert.ok(model.sprint && model.blend === 1)
  drive(0.4, 190)
  assert.ok(model.sprint)
  drive(0.5, -80)
  assert.ok(!model.sprint && model.mirror)
  const angle = model.yaw
  drive(0.2, 0, 0, true)
  assert.equal(model.yaw, angle)
  drive(0.8, 80, -80)
  assert.ok(!model.mirror && model.angle > 0.5)
  drive(2, 0)
  assert.ok(!model.walking && !model.sprint && !model.turning)
}
const circle = Array.from({ length: 65 }, (_, i) => ({
  x: 32 * Math.cos((i * Math.PI) / 32),
  y: 32 * Math.sin((i * Math.PI) / 32),
  t: i * 12,
}))
assert.ok(loop([{ x: 110, y: 200, t: -40 }, ...circle]))
assert.ok(!loop(circle.map((p) => ({ ...p, x: 0 }))))
console.log(
  'All four 64-frame loops, pal assets, contacts, 300 photo swaps, pinwheel, click frames, gestures, and motion traces at 30–144 Hz passed.',
)
