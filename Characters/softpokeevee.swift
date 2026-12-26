import AppKit

private enum Eon: Int, CaseIterable {
    case eevee = 133, vaporeon, jolteon, flareon, espeon = 196, umbreon

    var coat: String {
        switch self {
        case .eevee: return "BF7743"
        case .vaporeon: return "42BED3"
        case .jolteon: return "FBCB39"
        case .flareon: return "ED6931"
        case .espeon: return "D9A8D3"
        case .umbreon: return "272535"
        }
    }

    var accent: String {
        switch self {
        case .eevee: return "FFBE75"
        case .vaporeon: return "28C7EC"
        case .jolteon: return "FFCC22"
        case .flareon: return "FF7335"
        case .espeon: return "E34882"
        case .umbreon: return "FFD04A"
        }
    }

    func pal(_ stage: Int) -> Pal {
        var rig = SoftRig()
        let name: String
        rig.profile = true
        rig.fur = coat
        rig.accent = accent
        rig.eye = ""
        rig.tail = 0
        rig.head = 17.6
        rig.headY = 0.9
        rig.rump = 11.4
        rig.chest = 11.1
        rig.back = 13.8
        rig.paw = 3.8
        switch self {
        case .eevee:
            name = "Eevee"
            rig.gait = .bound
            rig.under = "84432A"
            rig.head = 19.1
            rig.headY = 0.89
            rig.back = 11
            rig.leg = 18.5
            rig.paw = 4.3
            rig.bounce = 1.1
            rig.stride = 0.78
        case .vaporeon:
            name = "Vaporeon"
            rig.gait = .canter
            rig.under = "247C9E"
            rig.back = 15.5
            rig.bounce = 0.82
            rig.leg = 20
        case .jolteon:
            name = "Jolteon"
            rig.gait = .gallop
            rig.under = "D69021"
            rig.stride = 1.14
            rig.leg = 23.5
        case .flareon:
            name = "Flareon"
            rig.gait = .bound
            rig.under = "BE3A24"
            rig.back = 12.6
            rig.leg = 20
            rig.paw = 4.1
            rig.stride = 0.94
        case .espeon:
            name = "Espeon"
            rig.gait = .canter
            rig.under = "AC739D"
            rig.rump = 10
            rig.chest = 9.8
            rig.paw = 3.4
            rig.leg = 24
            rig.bounce = 0.8
        case .umbreon:
            name = "Umbreon"
            rig.gait = .gallop
            rig.under = "131321"
            rig.leg = 23
            rig.back = 14.5
            rig.stride = 1.06
        }
        let back = rig.back
        rig.headArt = head
        rig.bodyArt = { b in body(b, back) }
        rig.portrait = portrait
        return Pal(id: "dex-\(rawValue)", name: name, family: "Eevee", stage: stage,
                   color: accent, power: "", draw: rig.draw)
    }

    private func head(_ h: SoftPart) {
        let travel = h.a.travel ?? .preview(h.a)
        let fast = travel.fast * travel.weight
        let phase = travel.cycle * 2 * .pi
        let yaw = atan2(h.scene.s, h.scene.c) + h.yaw
        let profile = sin(yaw)
        let rake = fast * (10 + 2 * sin(phase - 0.6)) + h.sway * 1.4
        let dark = self == .eevee ? "57302A" : "31243B"
        let cream = "FFE6A2"
        let navy = "225275"
        for s in [-1.0, 1] {
            let flick = h.flick * (s < 0 ? 1 : 0.3)
            let width: Double, top: Double
            switch self {
            case .eevee: (width, top) = (30, 34)
            case .vaporeon: (width, top) = (34, 20)
            case .jolteon: (width, top) = (24, 36)
            case .flareon: (width, top) = (22, 35)
            case .espeon: (width, top) = (35, 28)
            case .umbreon: (width, top) = (20, 36)
            }
            // Stagger the two ears in profile and fold the tips back on the stride.
            let far = s * profile
            let beat = fast * sin(phase - 0.65 * far - 0.8)
            let x = s * (width + 3 * flick - 2 * fast)
            let y = top - 5 * flick - 3 * far - fast * (self == .jolteon ? 8 : 6) + 1.9 * beat
            let z = -6 - rake + 7 * far - 3 * flick
            let base = h.world(V(s * 10, 10, 3 * far))
            // Keep the far pinna visible over the forehead. At full stride
            // it lags the near ear but never folds down into the crown.
            let lift = self == .eevee ? max(0,far) * (1-h.scene.tuck) : 0
            let end = h.world(V(x, y + lift*(3+6*fast), z + lift*(3+4*fast)))
            let a = h.scene.project(base), b = h.scene.project(end)
            let d = max(1, hypot(b.x - a.x, b.y - a.y))
            let dx = (a.y - b.y) / d, dy = (b.x - a.x) / d
            let perp = h.scene.screenVector(dx,dy) * h.size.x
            func point(_ t: Double, _ w: Double) -> V {
                let curve = self == .eevee ? s * (1.35 + 0.55 * beat) * sin(.pi*t) : 0
                return base + (end - base) * t + perp * (w + curve)
            }
            let depth = max((a.z + b.z) * 0.5, h.scene.project(h.center).z + 1)
            if h.a.bones { h.scene.links.append((base, end)) }
            let facing = self == .eevee ? 1.60*cos(yaw) - 0.04*far : 1.5*cos(yaw) - 0.82*far
            let visible = min(1, max(0, facing))
            let lining = self == .eevee ? visible*visible*(3-2*visible) : visible
            if self == .vaporeon {
                let outer = h.world(V(x, y + 5, z - 3))
                let low = h.world(V(s * 24, 2, -10 - rake))
                let joint = h.world(V(s * 12, 4, -1))
                h.scene.polygon([base, outer, low, joint], navy, depth: depth)
                if lining > 0 {
                    let anchor = (base + joint) * 0.5
                    h.scene.polygon([anchor, anchor + (outer - anchor) * (0.85 * lining),
                                     anchor + (low - anchor) * (0.9 * lining), joint], cream, depth: depth + 0.1)
                }
                continue
            }
            // Match the inner color to the same leaf-shaped outline at every angle.
            func rim(_ t: Double) -> Double {
                let taper = self == .umbreon ? 0.48 : 0.77
                return (self == .eevee ? 7.5 : 6.6) * pow(max(0, sin(.pi * (0.16 + t * 0.84))), taper)
            }
            func leaf(_ start: Double, _ stop: Double, _ width: Double, _ ink: String, _ z: Double) {
                var line = [V]()
                for s in [1.0,-1] {
                    for i in 0...12 {
                        let t = start + (stop - start) * Double(s > 0 ? i : 12 - i) / 12
                        line.append(point(t, s * width * rim(t)))
                    }
                }
                h.scene.polygon(line, ink, depth: z)
            }
            leaf(0, 1, 1, coat, depth)
            if self == .umbreon { leaf(0.49, 0.71, 1, accent, depth + 0.1) }
            else if lining > 0.01 {
                // Shorten the inset as the ear turns edge-on so it never
                // flashes as a long, hairline stroke.
                let inset = self == .eevee ? 0.28*(1-lining) : 0
                let pigment = self == .eevee ? dark + String(format:"%02X",Int(255*min(1,lining*2))) : dark
                let inner = self == .eevee ? 0.35 + 0.34*lining : 0.69*lining
                leaf(0.08+inset, 0.89-inset, inner, pigment, depth + 0.1)
            }
            switch self {
            case .espeon:
                h.taper((s * 12, -4, 1), (s * 25, -10, -4 - rake), 6.5, 0.7, coat)
                h.taper((s * 12, -3, 1), (s * 22, -2, -6 - rake), 5, 0.7, coat)
            case .jolteon:
                h.taper((s * 10, 2, -4), (s * 22, 5, -11), 8, 0.6, coat)
                h.taper((s * 12, -4, -4), (s * 21, -7, -10), 6, 0.55, coat)
            default: break
            }
        }
        if self == .vaporeon {
            h.taper((0, 13, 1), (0, 34, -10 - rake), 7.5, 0.4, navy)
            h.taper((0, 15, 6), (0, 30, -7 - rake), 4.5, 0.5, cream)
        }
    }

    private func portrait(_ p: Pen, _ h: SoftPart) {
        let f = FaceTurn(h), q = h.scene.project(h.center)
        let travel = h.a.travel ?? .preview(h.a)
        let fast = travel.fast * travel.weight
        let phase = travel.cycle * 2 * Double.pi
        let swish = h.sway * (1 - fast) + fast * sin(phase - 0.8)
        let blink = max(0, 1 - abs(h.a.time.truncatingRemainder(dividingBy: 3.75) - 2.4) * 11)
        let closed = max(blink, travel.asleep, h.scene.tuck, h.a.action == .gentle ? h.a.pulse : Gesture(h.a,travel).fall)
        let side = f.profile
        let front = 1 - f.ease(76, 120)
        let rear = f.ease(105, 160)
        let t = min(1, f.angle / 90)
        let x = t * (0.58 + 0.42 * t * t)
        let y = f.baseline - 1.3
        let flash = self == .jolteon
        let ink = "251B24"
        let iris = self == .umbreon ? "FF5846" : (self == .espeon ? "674881" : ink)
        let fierce = self == .umbreon || flash
        p.group(q.x, q.y, f.tilt, f.sign * h.size.x, h.size.y) {
            let fire = self == .flareon
            let water = self == .vaporeon
            let ruff = water || flash ? "FFF7DF" : (fire ? "FFE6A2" : "FFE3B5")
            if self == .eevee || fire || water || flash {
                let w = fire ? 1.08 : 0.96
                let follow = self == .eevee ? 1.2*travel.weight*sin(phase-1.65) : 0
                p.group(-side * (6 + fast * 5), 11.2 - rear * 5 + follow, -0.22 * side + 0.045*follow, w, 1 - 0.42 * travel.asleep) {
                    if flash {
                        p.poly([(-11,-5),(-24,-13),(-19,-3),(-27,0),(-18,5),(-21,12),(-10,9),
                                (-9,17),(-3,12),(0,20),(5,10),(14,14),(12,7),(23,8),(17,1),
                                (24,-6),(11,-3)], ruff)
                    } else if water {
                        p.poly([(-10,-5),(-23,-9),(-20,-1),(-25,3),(-16,6),(-15,11),
                                (-7,10),(0,14),(7,10),(15,11),(16,6),(24,3),(20,-1),(22,-8),(10,-4)],ruff)
                    } else if self == .eevee {
                        // One continuous ruff, with the weight of the chest
                        // trailing the head by a fraction of a stride.
                        let c = p.c
                        c.move(to:.init(x:0,y:-9))
                        c.addQuadCurve(to:.init(x:20,y:-6+swish),control:.init(x:14,y:-7))
                        c.addQuadCurve(to:.init(x:16.5,y:1),control:.init(x:20,y:-2))
                        c.addQuadCurve(to:.init(x:19,y:4),control:.init(x:17,y:3))
                        c.addQuadCurve(to:.init(x:13,y:6),control:.init(x:17,y:6))
                        c.addQuadCurve(to:.init(x:5,y:12),control:.init(x:11,y:12))
                        c.addQuadCurve(to:.init(x:0,y:15+follow),control:.init(x:3,y:15))
                        c.addQuadCurve(to:.init(x:-6,y:12),control:.init(x:-4,y:14))
                        c.addQuadCurve(to:.init(x:-15,y:6),control:.init(x:-13,y:12))
                        c.addQuadCurve(to:.init(x:-20,y:4),control:.init(x:-18,y:6))
                        c.addQuadCurve(to:.init(x:-17,y:0),control:.init(x:-18,y:3))
                        c.addQuadCurve(to:.init(x:-21,y:-6-swish),control:.init(x:-20,y:-2))
                        c.addQuadCurve(to:.init(x:0,y:-9),control:.init(x:-13,y:-7))
                        c.closePath(); c.setFillColor(p.color(ruff)); c.fillPath()
                    } else {
                        p.oval(0,1,17.5,11.5,ruff)
                        for s in [-1.0,1] {
                            p.oval(s * 10,4,7,7,ruff)
                            p.poly([(s*10,-7),(s*21,-6+swish),(s*17,1),(s*20,5),(s*11,6)],ruff)
                        }
                        p.poly([(-9,6),(-6,15),(-3,12),(1,17),(6,10),(11,6)],ruff)
                    }
                }
            }
            p.oval(0,0,18.1 - side,16.4,coat)
            if water {
                let c = p.c
                c.saveGState()
                c.addEllipse(in: CGRect(x: -18.1 + side, y: -16.4, width: 36.2-2*side, height: 32.8))
                c.clip()
                let edge = -8.8 + rear * 24
                p.poly([(-20,-20),(20,-20),(20,edge-4),(x*10,edge+2),(-20,edge+2*side)],"205276")
                c.restoreGState()
            }
            if flash {
                p.poly([(-14,3),(-24,7),(-18,-3),(-26,-9),(-15,-8),(-18,-17),
                        (-8,-12),(-3,-23),(3,-14),(10,-18),(13,-9),(19,-5),(13,4)],coat)
            }
            if self == .eevee {
                p.poly([(-9,-10),(-6,-20),(-2,-15),(2,-22),(5,-15),(10,-18),(9,-9)],coat)
            }
            if fire {
                p.group(3*x,-12 + 5*rear, -0.22 - side*0.35) {
                    p.oval(0,0,9,9,ruff)
                    p.poly([(-8,0),(-10,-11),(-5,-7),(-2,-18+swish),(5,-10),(8,1)],ruff)
                }
            }
            if self == .espeon {
                for s in [-1.0,1] {
                    let w = s < 0 ? 1.0 : 1 - 0.85 * side
                    p.group(11*s,3,0,s*w,1) {
                        p.poly([(0,-6),(14,-3),(8,1),(17,9),(4,6),(0,10)],coat)
                    }
                }
            }
            if front < 0.01 { return }
            if self == .umbreon || self == .espeon {
                let gem = self == .espeon
                let scale = front * (1 - 0.3 * side)
                p.group(11.5 * x,-7.1,0,scale,sqrt(front)) {
                    p.oval(0,0,gem ? 3.3 : 4.9,gem ? 4 : 6.4,gem ? "CF2456" : accent)
                    if gem { p.dot(-0.8,-1.4,1.1,"FF9CA6") }
                    else { p.oval(0,0,2.5,3.8,coat) }
                }
            }
            let nose = (14.4 + 4 * front) * x
            let ny = y + 3.1 + 1.2 * sin(t * .pi)
            p.oval(nose * 0.83,ny + 1.7,5.4*front,4.2,coat)
            p.oval(nose,ny,1.85*front,1.35*front,ink)
            if self != .umbreon {
                p.group(nose-0.7*side,ny+2.4*front,0,front,front) {
                    p.curve((-3.2,0),(-2,1.8),(-0.9,1.1),(0,0),ink,1.05)
                    if side < 0.86 { p.curve((0,0),(0.8,1.1),(2,1.8),(3.2,0),ink,1.05) }
                }
            }
        }
        f.clipped(p) {
            for s in [-1.0, 1] {
                let ex = f.x(s,8.05), ey = f.baseline - 1.3
                p.group(ex,ey,fierce ? -0.17*s : 0,f.width(s),1) {
                    if closed > 0.82 {
                        p.curve((-3,0),(-1,1.8),(1,1.8),(3,0),ink,1.35)
                    } else {
                        let r = (fierce ? 4.1 : 5.25) * (1 - 0.83 * closed)
                        p.oval(0,0,3.55,r,iris)
                        if iris != ink { p.oval(0,0,1.55,r*0.8,ink) }
                        if fierce { p.line([(-3.3*s,-r+0.55),(3.9*s,-r-0.05)],ink,1.3) }
                        p.dot(-0.8*f.sign,-r*0.4,1.14*(1-closed),"FFFDF2")
                    }
                }
            }
        }
    }

    private func body(_ b: SoftPart, _ back: Double) {
        let travel = b.a.travel ?? .preview(b.a)
        let fast = travel.weight * travel.fast
        let phase = travel.cycle * 2 * .pi
        let wave = 3 * (sin(phase - 1.8) * travel.weight + b.sway * (1 - travel.weight))
        let lift = (1 - fast) * 16 + 4 + wave + travel.sit * 12 - travel.asleep * 13
        let trail = sin(phase - 2.5) * fast
        let drift = 6 * sin(b.a.time * 3.2 - 1) * (1 - fast) + 4 * trail
        let carry = -tanh(3.2 * b.scene.s + 1.4) * b.scene.c * abs(b.scene.c)
        let sweep = drift + carry * (self == .espeon ? 27 : 22) - 9 * travel.bank
        let root = (0.0, 3.0, -back - 4)
        switch self {
        case .eevee, .flareon:
            let fire = self == .flareon
            let cream = fire ? "FFE6A2" : "FFDEAB"
            let plume = fire ? cream : coat
            let r = fire ? 13.2 : 10.7
            let end = -back - (fire ? 26 : 23) - 6 * fast
            let puff = (sweep, lift * 0.8 + (fire ? 4 : 2) * trail, end)
            b.linked(root, puff, 4.5, r, plume)
            b.linked(puff, (sweep, lift + 6, end - 8), r, 5, plume)
            b.linked((sweep, lift + 3, end - 5), (sweep, lift + 13 + 4 * trail, end - 13 - 3 * fast), r * 0.77, 0.7, cream)
            if fire {
                b.taper(puff, (sweep, lift + 20, end - 3 - 9 * fast), r, 0.7, cream)
                b.taper(puff, (sweep, lift - 1, end - 17), r, 0.7, cream)
            }
        case .vaporeon:
            let navy = "225275"
            for j in 0..<4 {
                let z = 5 - Double(j) * 6
                b.taper((0, 10, z), (0, 14, z - 5), 3, 0.6, navy)
            }
            let bend = (sweep * 0.5, 2.5 + 3 * sin(phase) * fast + travel.sit * 9, -back - 21)
            let tip = (sweep, lift * 0.47 + travel.sit * 9 + 5 * trail, -back - 35)
            b.linked(root, bend, 7.6, 4.5, coat)
            b.linked(bend, tip, 4.5, 2.8, coat)
            for s in [-1.0, 1] {
                let fin = (sweep + 5 * s, tip.1 + s * 4, tip.2 - 5)
                b.linked(tip, fin, 2.7, 4.3, coat)
                b.linked(fin, (sweep + 10 * s, tip.1 + s * 7 + wave + 4 * trail, tip.2 - 13), 4.3, 0.7, coat)
            }
        case .jolteon:
            let flare = fast * (2.5 + 2 * sin(phase))
            for s in [-1.0, 1] {
                b.taper((s * 4, 2, -back), (s * 17, 4, -back - 16 - flare), 7, 0.6, coat)
                b.taper((s * 4, 6, -back), (s * 11, 16 - 5 * fast, -back - 13 - flare), 6.5, 0.55, coat)
            }
            b.linked(root, (0, 10 + wave, -back - 25 - flare), 8, 0.55, coat)
        case .espeon:
            let arch = (sweep, lift + 1 + 6 * trail, -back - 31 - 6 * fast)
            let bend = (sweep * 0.4, 6 + 9 * travel.sit + 3 * fast * sin(phase), -back - 21)
            let bendIn = (sweep * 0.25, bend.1 - 3, bend.2 + 6)
            let bendOut = (sweep * 0.57, bend.1 + 4, bend.2 - 4)
            b.linked(root, bendIn, 2.5, 2.2, coat)
            b.linked(bendIn, bend, 2.2, 2.1, coat)
            b.linked(bend, bendOut, 2.1, 2, coat)
            b.linked(bendOut, arch, 2, 2, coat)
            for s in [-1.0, 1] {
                let fork = (sweep + s * 5, arch.1 + 6 + s * 6, arch.2 - 6)
                let curve = (sweep + s * 3, arch.1 + 4 + s * 5, arch.2 - 2.5)
                b.linked(arch, curve, 2, 1.9, coat)
                b.linked(curve, fork, 1.9, 1.8, coat)
                b.linked(fork, (sweep + s * 9, fork.1 + wave + 3 * fast * cos(phase), arch.2 - 13), 1.8, 1, coat)
            }
        case .umbreon:
            let end = -back - 25 - fast * 7
            let wag = lift + 4 * trail
            let mid = (sweep * 0.65, wag * 0.8, end + 6)
            let band = (sweep, wag + 1, end)
            b.linked(root, mid, 3, 6.5, coat)
            b.linked(mid, band, 6.9, 5.7, accent)
            b.linked((sweep, wag + 3, end - 2), (sweep, wag + 10, end - 9), 5.3, 1.5, coat)
            for s in [-1.0, 1] {
                let facing = min(1, max(0, -s * b.scene.s * 1.5))
                if facing > 0.02 {
                    b.oval(s * 10.2, 2, -back, 1.6 * facing, 5 * facing, 4.6 * facing, accent)
                    b.oval(s * 10.7, 2, -back, 1.2 * facing, 2.7 * facing, 2.5 * facing, coat)
                }
            }
        }
    }

}

let family_softpokeevee: [Pal] = Eon.allCases.enumerated().map { $0.element.pal($0.offset + 1) }
