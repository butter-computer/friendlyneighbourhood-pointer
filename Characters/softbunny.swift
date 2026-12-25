import AppKit

let family_softbunny: [Pal] = (1...3).map { stage in
    let i = stage-1
    let name = ["Tuffet", "Cowslip", "Longspring"][i]
    let fur = ["B3A5A2","96857A","6A6575"][i]
    let dark = ["897771","706057","4F485B"][i]
    let pink = ["E69A9E","E48882","E6A7AE"][i]
    let milk = "FFF3E4"
    var rig = SoftRig()
    rig.gait = .bound
    rig.fur = fur
    rig.under = dark
    rig.eye = "241926"
    rig.accent = pink
    rig.head = [17.6,16.8,15][i]
    rig.headY = [0.96,0.9,0.93][i]
    rig.rump = [13,14.5,15][i]
    rig.chest = [10.5,11,11.5][i]
    rig.back = [9,10.5,12.5][i]
    rig.leg = [17,18.8,22][i]
    rig.paw = [4.5,4.6,5.3][i]
    rig.stride = [0.77,0.94,1.11][i]
    rig.bounce = [1.38,1.45,1.5][i]
    rig.tail = 0
    rig.headArt = { h in
        for side in [-1.0,1.0] {
            let stride = h.a.travel ?? .preview(h.a)
            let flickBack = stride.fast*stride.weight*sin(2*Double.pi*stride.cycle-1.4)
            let motion = h.sway * 1.7 + flickBack*1.3
            let twitch = h.flick*(side > 0 ? 1 : 0.42)
            if i == 0 {
                let x = 21 + twitch*5 + motion
                let z = -2 - 10*h.a.speed
                h.taper((10*side,11,0),(18*side,9,-1),5,5.5,fur)
                h.taper((18*side,9,-1),(x*side,-9,z),5,5.6,fur)
                h.taper((18*side,8,2),(x*side,-9,z+3.3),2.8,2.5,dark)
            } else {
                let bend = h.a.speed*13 + 4*flickBack + 4*twitch + (h.a.action == .sleep ? 10 : 0)
                let width = (i == 1 ? 15.0 : 7.0) + 5*twitch + motion
                let y = (i == 1 ? 23.0 : 25.0) - 0.38*bend
                let z = (i == 1 ? -3.0 : -9.0) - bend
                h.taper((7*side,9,-1),(width*side,y,z),4.7,5,fur)
                h.taper((7*side,13,2.3),(width*side,y,z+3.2),2.2,2.6,pink)
                if i == 2 { h.ball(width*side,y+1,z-1,4.6,dark) }
            }
            h.ball(3.4*side,-6,13,4.6,milk)
        }
        if h.a.action == .volume {
            h.oval(0,-7.5,18.4,2.6,3.5*h.a.pulse+0.3,1.5,"EB747A")
        }
        h.oval(0,-3,17,2.45,1.75,1.8,"492F36")
    }
    let back = rig.back, rump = rig.rump
    rig.bodyArt = { b in
        b.ball(0,4+b.sway,-back-rump,5.65,milk)
    }
    rig.power = { p, a in
        let r = a.pulse
        guard r > 0.01 else { return }
        switch stage {
        case 1:
            for d in [-1.0,1.0] {
                let x = d*(20+23*a.u)
                let y = 36-13*r
                p.dot(x,y,7*r,milk)
                p.dot(x+9*d,y+3,4*r,pink)
            }
        case 2:
            let x = -45*cos(.pi*a.u)
            p.group(x,24-69*r,a.phase,r,r) {
                for d in [-1.0,1.0] {
                    p.oval(6*d,0,6,4,pink)
                    p.oval(0,6*d,4,6,pink)
                }
                p.dot(0,0,4,milk)
            }
        default:
            for d in [-1.0,1.0] {
                let y = 44-86*a.u
                let x = d*(32+18*r)
                p.curve((x-12*d,y+22),(x-6*d,y+16),(x,y+9),(x,y),pink,4*r)
                p.star(x,y,7*r,milk)
            }
        }
    }
    return Pal(id:"bunny-\(stage)", name:name, family:"Rabbits", stage:stage, color:pink,
               power:["Cotton Puff", "Clover Leap", "Moon Bound"][i], draw:rig.draw)
}
