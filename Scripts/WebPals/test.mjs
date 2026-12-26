import assert from 'node:assert/strict'
import { readFileSync, statSync } from 'node:fs'
import { album } from '../../Site/photos.js'
import { Motion, loop } from '../../Site/motion.js'

const assets = new URL('../../Site/assets/pals/', import.meta.url)
const pals = JSON.parse(readFileSync(new URL('pals.json', assets)))
assert.equal(pals.length, 14)
for (const { id, paws } of pals) {
  assert.equal(paws.length, 13)
  for (const contacts of paws) {
    assert.equal(contacts.length, 4)
    assert.ok(contacts.every((n) => Number.isFinite(n) && Math.abs(n) < 60))
  }
  for (const type of ['idle', 'walk', 'run', 'grip', 'rest']) {
    assert.ok(statSync(new URL(id + '-' + type + '.webp', assets)).size > 0)
  }
}
// Every drop consumes one print, leaves the other two alone, and puts
// the previous pal at the back of the queue.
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
    assert.ok(![current, ...old].includes(deck.photos[slot]))
    assert.equal(new Set([deck.current, ...deck.photos]).size, 4)
    for (const j of [0, 1, 2]) if (j !== slot) assert.equal(deck.photos[j], old[j])
    seen.add(deck.photos[slot])
  }
  assert.equal(seen.size, ids.length)
}
for (const hz of [30, 60, 90, 120, 144]) {
  const dt = 1 / hz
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
  'All pal assets, contacts, 300 photo swaps, gesture recognition, and motion traces at 30–144 Hz passed.',
)
