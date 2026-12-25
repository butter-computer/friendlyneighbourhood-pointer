import AppKit

let family_softdog: [Pal] = (1...3).map { stage in
    let i = stage - 1
    let age = Double(i)
    let coat = ["E6AB68", "E2863F", "C96025"][i]
    let shade = ["BC783A", "B45524", "963E18"][i]
    let cream = "FFF0CD"
    let coal = "2B2023"
    let gold = ["E6AB38", "F3A32D", "E86A30"][i]
    var rig = SoftRig()
    rig.fur = coat
    rig.under = shade
    rig.eye = coal
    rig.accent = gold
    rig.head = 19.0 - 0.54 * age
    rig.headY = 0.96 - 0.06 * age
    rig.chest = 11.6 + 1.3 * age
    rig.rump = 12.6 + age
    rig.back = 10.0 + 2.65 * age
    rig.leg = 18.4 + age * 3.6
    rig.paw = 4.55 + 0.33 * age
    rig.stride = 0.72 + 0.17 * age
    rig.bounce = 1.43 - 0.16 * age
    rig.tail = 26 + age * 3.2
    rig.plume = 6.4 + age * 1.2
    rig.tip = cream
    rig.curl = 1.88 + age * 0.255
    rig.headArt = { q in
        let visible = 1 - FaceTurn(q).ease(90,125)
        let snout = 13.5 + age * 1.04 - 3*(1-visible)
        for s: Double in [-1,1] {
            let yaw = 14.6 - 1.5 * age + q.flick * 2.0 * s
            let y = 20 + 2 * age - q.flick * 2.1
            q.taper((s * 10.3,10.5,-2.8),(s * yaw,y,-0.6),7,2.8 - age * 0.35,coat)
            q.taper((s * 11.2,13.4,1.9),(s * yaw,y - 1.4,1.5),3.3,0.88,shade)
            q.oval(s * 9,-7.1,10.8,6.4,5,4,cream)
            q.oval(s * 7.8,6.7,13.3,2.5,1.5,1.2,cream)
        }
        q.oval(0,-7.7,snout,9.6,6.2,5.7,cream)
        q.oval(0,-3.7 + q.sway * 0.25,snout + 4.4*visible,3.65*visible,2.55*visible,2.6*visible,coal)
    }
    rig.power = { p, a in
        p.alpha(a.pulse) {
            switch stage {
            case 1:
                let x = 57 * cos(a.phase)
                let y = 23 - 65 * abs(sin(a.phase))
                p.dot(x,y,6,gold)
                p.dot(x - 1.6,y - 2,1.5,cream)
            case 2:
                for sign: Double in [-1,1] {
                    p.group(sign * (28 + 30 * a.u),-23 - a.pulse * 12,sign * 0.65) {
                        p.line([(0,0),(0,11)],gold,4.5)
                        p.line([(9,7),(11,13)],gold,3.5)
                    }
                }
            default:
                for k in 0..<3 {
                    let angle = a.phase + Double(k) * 2.0944
                    p.group(54 * cos(angle),42 * sin(angle),angle + a.phase) {
                        p.oval(0,0,4.4,9,gold)
                        p.line([(0,0),(0,10)],shade,1.5)
                    }
                }
            }
        }
    }
    return Pal(id:"shiba-\(stage)",name:["Kome","Mugi","Hinoki"][i],family:"Shibas",stage:stage,
               color:coat,power:["Fetch","Yip","Maple spin"][i],draw:rig.draw)
}
