import AppKit

// The cub's soft cheeks and low, wide ears give way to a long swimmer's
// profile. Keep the chin stripe continuous as the muzzle grows.
let family_softotter: [Pal] = (1...3).map { stage in
    let i = stage - 1
    let age = Double(i)
    let coat = ["AD7553", "86513E", "71473B"][i]
    let shade = ["784D39", "61382E", "41292B"][i]
    let milk = ["FFE3BC", "F2C290", "E1B58E"][i]
    let drop = ["63BFD6", "329FC9", "2C85B9"][i]
    let nose = "221B21"
    var rig = SoftRig()
    rig.gait = .bound
    rig.fur = coat
    rig.under = shade
    rig.eye = "201920"
    rig.accent = drop
    rig.head = 18.4 - 0.6 * age
    rig.headY = 0.91 - 0.035 * age
    rig.rump = 12.2 + age * 0.7
    rig.chest = 11.4 + age * 0.55
    rig.back = 10.0 + age * 4
    rig.leg = 16.8 + age * 1.35
    rig.paw = 4.1 + 0.32 * age
    rig.stride = 0.75 + age * 0.14
    rig.bounce = 1.18 - age * 0.24
    rig.tail = 20 + age * 10
    rig.plume = 5.8 + age * 0.7
    rig.curl = 0.31 - age * 0.15
    rig.headArt = { q in
        let visible = 1 - FaceTurn(q).ease(90,125)
        let noseZ = 18.4 + 1.05 * age - 3*(1-visible)
        for s: Double in [-1,1] {
            let y = 10.6 - age * 1.3 - q.flick * 1.5
            let r = 4.9 - 0.45 * age
            q.ball(s * 14.1,y,-3,r,coat)
            q.ball(s * 14.5,y,0,r * 0.5,shade)
            q.oval(s * 4.6,-6.1,noseZ - 6,7.3 - 0.6 * age,5.9,4.9,milk)
        }
        q.oval(0,-7,noseZ - 5.4,7,6,6.2,milk)
        q.oval(0,-2.9 + q.sway * 0.3,noseZ,3.9*visible,2.3*visible,2.6*visible,nose)
    }
    rig.power = { p, a in
        p.alpha(a.pulse) {
            let r = 12 + 51 * a.u
            switch stage {
            case 1:
                p.oval(0,35,r,r * 0.23,"",drop,2.8)
            case 2:
                for s: Double in [-1,1] {
                    let x = s * (23 + 31 * a.u)
                    let y = 31 - 58 * a.pulse
                    p.group(x,y,s * (a.u - 0.5)) {
                        p.oval(0,0,4,6,drop)
                        p.dot(0,13,2.4,drop)
                    }
                }
            default:
                for s: Double in [-1,1] {
                    let x = s * (21 + 29 * a.u)
                    let y = 27 - 68 * a.pulse
                    p.curve((s * 19,32),(s * 49,28),(x + s * 8,y + 22),(x,y),drop,3)
                    p.dot(x - s * 5,y - 9,3.6,drop)
                }
            }
        }
    }
    return Pal(id:"otter-\(stage)",name:["Piplet","Rill","Tarn"][i],family:"Otters",stage:stage,
               color:coat,power:["Ripple","Skip","Twin wakes"][i],draw:rig.draw)
}
