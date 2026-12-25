import AppKit

// Inspect only the last stroke, once the pointer settles. A second lap
// extends the same gesture, so the hearts never interrupt the run.
struct CircleLove {
    private var path: [(point: CGPoint, time: Double)] = []

    mutating func reset() { path.removeAll(keepingCapacity: true) }

    mutating func update(_ point: CGPoint, _ now: Double, held: Bool) -> Bool {
        guard !held else { reset(); return false }
        guard let last = path.last, now >= last.time, now-last.time < 0.3 else {
            reset()
            path.append((point, now))
            return false
        }
        if hypot(point.x-last.point.x, point.y-last.point.y) >= 2.25 {
            path.removeAll { now-$0.time > 2.2 }
            path.append((point, now))
            return false
        }
        guard now-last.time >= 0.12 else { return false }
        let finished = hasLoop(endingAt: last.time)
        reset()
        path.append((point, now))
        return finished
    }

    private func hasLoop(endingAt stop: Double) -> Bool {
        guard path.count >= 9 else { return false }
        // Allow a short tail after the final loop and any lead-in before it.
        var tail = 0.0
        for end in stride(from: path.count-1, through: 8, by: -1) {
            let (origin, time) = path[end]
            if stop-time > 0.18 { break }
            var x = 0.0, y = 0.0, twiceArea = 0.0, length = 0.0
            for start in (0..<end).reversed() {
                let q = path[start].point
                let dx = q.x-origin.x, dy = q.y-origin.y
                length += hypot(dx-x, dy-y)
                twiceArea += x*dy - y*dx
                x = dx; y = dy
                guard end-start >= 8, length >= 76, tail <= length*0.22 else { continue }
                let gap = hypot(x, y)
                guard gap <= length*0.135 else { continue }
                // Signed area cancels reversals. Circularity approaches one
                // for a round loop and zero for a back-and-forth shake.
                let perimeter = length+gap
                if 2 * Double.pi * abs(twiceArea) > 0.72 * perimeter * perimeter { return true }
            }
            let before = path[end-1].point
            tail += hypot(before.x-origin.x, before.y-origin.y)
        }
        return false
    }

    static func draw(_ p: Pen, _ u: Double) {
        // Tagalong's gentle hearts, projected into the overlay's y-down space.
        for i in 0..<4 {
            let k = 1.5*u - 0.15*Double(i)
            guard k > 0, k < 1 else { continue }
            let side = i < 2 ? -1.0 : 1.0
            let x = side * (i.isMultiple(of: 2) ? 0.85 : 1.2) + 0.06*sin(k*5 + Double(i))
            let size = 6.24*sin(.pi*k)
            p.group(48*x, -6-40*k, 0, size, size) {
                let c = p.c
                c.move(to: CGPoint(x: 0, y: 0.9))
                c.addCurve(to: CGPoint(x: 0, y: -0.45), control1: CGPoint(x: -1.5, y: -0.2), control2: CGPoint(x: -0.7, y: -1.2))
                c.addCurve(to: CGPoint(x: 0, y: 0.9), control1: CGPoint(x: 0.7, y: -1.2), control2: CGPoint(x: 1.5, y: -0.2))
                c.setFillColor(p.color("FF6F91"))
                c.fillPath()
            }
        }
    }
}
