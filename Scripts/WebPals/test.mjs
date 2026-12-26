import assert from 'node:assert/strict'
import { readFileSync, statSync } from 'node:fs'
import { RollClock, Pinwheel, tapDuration, tapFrame, reachFrame } from '../../Site/gestures.js'
import { TypingTempo, demos } from '../../Site/demos.js'
import { Motion, loop } from '../../Site/motion.js'

const assets = new URL('../../Site/assets/pals/', import.meta.url)
const pals = JSON.parse(readFileSync(new URL('pals.json', assets)))
assert.deepEqual(
  pals.map((p) => p.id),
  ['dex-133', 'bunny-2', 'soot', 'snow', 'puddle', 'clover', 'biscuit', 'dex-092', 'shiba-1'],
)
assert.equal(pals.find((p) => p.id === 'puddle').toy, 'beach ball')
assert.equal(pals.find((p) => p.id === 'dex-092').toy, 'moon')
assert.equal(new Set(pals.map((p) => p.toy)).size, 9)
for (const { id, paws } of pals) {
  function dimensions(name, width, height) {
    const sheet = readFileSync(new URL(id + '-' + name + '.webp', assets))
    assert.equal(sheet.toString('ascii', 8, 16), 'WEBPVP8L')
    const size = sheet.readUInt32LE(21)
    assert.equal(1 + (size & 0x3fff), width)
    assert.equal(1 + ((size >>> 14) & 0x3fff), height)
  }
  if (['soot', 'puddle', 'dex-092', 'dex-133'].includes(id)) dimensions('perch', 2048, 2048)
  dimensions('demo', 16 * 180, 2 * 180 * demos.length)
  dimensions('toy', 112, 112)
  dimensions('roll', 32 * 124, 16 * 124)
  assert.equal(paws.length, 13)
  for (const contacts of paws) {
    assert.equal(contacts.length, 4)
    assert.ok(contacts.every((n) => Number.isFinite(n) && Math.abs(n) < 60))
  }
  for (const type of ['walk', 'run', 'grip', 'tap', 'rest', 'roll']) {
    assert.ok(statSync(new URL(id + '-' + type + '.webp', assets)).size > 0)
  }
}
const slowKeys = new TypingTempo(),
  quickKeys = new TypingTempo()
for (let i = 0; i < 14; i++) {
  slowKeys.strike(400 * i)
  quickKeys.strike(70 * i)
  assert.equal(quickKeys.right, Boolean(i % 2))
}
assert.ok(quickKeys.duration < 120 && slowKeys.duration > 300)
assert.equal(quickKeys.frame(3000), null)
quickKeys.strike(4000)
assert.ok(Math.abs(quickKeys.duration - 205) < 1)
for (const hz of [30, 60, 90, 120, 144]) {
  const dt = 1 / hz
  for (const dir of [-1, 1]) {
    const stroke = new RollClock()
    stroke.push(dir * 40, 0)
    stroke.advance(60)
    assert.ok(stroke.low > 0 && stroke.phase === 0)
    stroke.advance(135)
    assert.ok(stroke.low === 1 && stroke.slide * dir > 0)
    stroke.advance(550)
    const height = stroke.low
    stroke.push(dir * 12, 550)
    assert.ok(Math.abs(stroke.low - height) < 1e-8)
    stroke.advance(1600)
    assert.equal(stroke.slide, 0)
    const roll = new RollClock()
    for (let i = 0; i < 3 * hz; i++) {
      const t = (i * 1000) / hz,
        before = roll.turns
      roll.push((dir * 1500) / hz, t)
      if (i > hz) assert.equal(roll.low, 1)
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
  'Nine pets and toys, six demo actions, typing tempo, contacts, pinwheel, click frames, gestures, and motion traces at 30–144 Hz passed.',
)
