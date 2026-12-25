import AppKit

let family_softfox: [Pal] = (1...3).map { stage in
    let i = stage - 1
    let name = ["Quince", "Sumac", "Cinderveil"][i]
    let fur = ["DC8440", "BF4720", "53333C"][i]
    let dark = ["A4562B", "8A301D", "36212A"][i]
    let glow = ["FFC461", "FF732B", "F45B47"][i]
    let cream = ["FFE7B8", "FFF0D7", "E9C8A4"][i]
    var rig = SoftRig()
    rig.fur = fur
    rig.under = dark
    rig.eye = i == 2 ? "FFC058" : "25151C"
    rig.accent = glow
    rig.head = [17.6, 16.2, 15.6][i]
    rig.headY = [0.94, 0.88, 0.86][i]
    rig.rump = [12, 12, 12.8][i]
    rig.chest = [11, 11.7, 13][i]
    rig.back = [10.5, 13.8, 15][i]
    rig.leg = [17, 21.5, 24][i]
    rig.paw = [4.2, 3.8, 4][i]
    rig.stride = [0.82, 1.03, 1.13][i]
    rig.bounce = [1.2, 1.02, 0.86][i]
    rig.tail = [24, 33, 37][i]
    rig.plume = [6.5, 8, 9.8][i]
    rig.curl = [0.98, 0.55, 0.91][i]
    rig.tip = cream
    rig.headArt = { h in
        for sign in [-1.0, 1.0] {
            let fold = h.flick * (sign > 0 ? 1 : 0.38)
            let top = [26.0, 24.0, 22.0][i] - 3 * fold
            let width = [19.0, 15.0, 13.5][i] + 4 * fold + h.sway
            let rake = -2 - 4*h.a.speed - 3*fold
            h.taper((10*sign, 8, 0), (width*sign, top, rake), 8.1, 1.1, fur)
            h.taper((10*sign, 12, 5.4), ((width-1)*sign, top-3, rake+2), 3.9, 0.95, dark)
            if i > 0 {
                h.taper((11*sign, -6, 5), ((19+Double(i))*sign, -6+h.sway, 0), 7, 0.9, fur)
            }
        }
        let visible = 1 - FaceTurn(h).ease(89,125)
        let snout = 12 + [6.0, 9.0, 11.0][i]*visible
        h.taper((0,-6,10), (0,-6,snout), 7, 3.5, cream)
        if h.a.action == .volume {
            h.oval(0,-9,snout+2.7,2.8,3.4*h.a.pulse+0.3,1.7,"E36661")
        }
        h.oval(0,-4.8,snout+2.2*visible,3.2*visible,2.5*visible,2.4*visible,"25151B")
    }
    rig.power = { p, a in
        guard a.pulse > 0.01 else { return }
        let size = 5*a.pulse
        switch stage {
        case 1:
            let x = 44*cos(a.phase), y = 33 - 73*a.pulse
            p.star(x,y,1.8*size,glow)
            p.star(x+7,y+10,0.7*size,cream)
        case 2:
            for sign in [-1.0, 1.0] {
                let x = sign*(37+16*a.pulse), y = 34 - 77*a.u
                p.curve((x-9*sign,y+18),(x-5*sign,y+12),(x+6*sign,y+7),(x,y),glow,size)
                p.dot(x,y,size*0.62,cream)
            }
        default:
            for j in 0..<3 {
                let t = a.phase + Double(j)*2.094395
                let x = cos(t)*55, y = sin(t)*44
                p.group(x,y,t) {
                    p.curve((-5,-23),(0,-17),(0,-9),(0,0),glow,1.2*size)
                    p.star(0,0,1.42*size,cream)
                }
            }
        }
    }
    return Pal(id:"fox-\(stage)", name:name, family:"Foxes", stage:stage, color:glow,
               power:["Quince Light", "Twin Embers", "Autumn Fire"][i], draw:rig.draw)
}
