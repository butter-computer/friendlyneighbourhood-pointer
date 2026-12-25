import AppKit

let family_softpokeghost:[Pal] = (0...2).map { i in
    let mist = i == 0, solid = i == 2
    let coat = ["251E30","614A89","514178"][i], edge = "372159"
    var r = PocketRig(fur:coat,under:edge,spark:"AC6BE3")
    r.arms = solid; r.legs = solid; r.hover = solid ? 0:12
    r.height = solid ? 22:15; r.belly = solid ? 21:6
    r.spine = solid ? 8:4; r.headRise = solid ? 5:3
    r.radius = mist ? 20:24; r.tall = mist ? 20:19
    r.paw = 6.8; r.hand = 6.3; r.spread = 11
    r.footOffset = 4.1
    r.stride = 1.15; r.balance = solid ? 2.6:0
    r.spring = solid ? 0.85:0
    r.details = { f in
        let h = f.head, t = f.a.time
        if mist {
            let q = f.s.project(h.center)
            // A single ragged violet mantle wraps the black orb.
            let c = f.s.p.c
            let points = (0..<72).map { j -> CGPoint in
                let w = Double(j)*Double.pi/36
                let drift = f.fast*max(0,-cos(w)*f.s.s)
                let reach = f.tr.paw(cos(w))*pow(abs(cos(w)),4)
                let wave = sin(5*w+1.4*t)+0.91*sin(9*w-2*t)+0.54*cos(14*w+t)
                let radius = 28+3.3*wave+8*reach+drift*11
                return CGPoint(x:q.x+cos(w)*radius,y:q.y+sin(w)*radius*0.97+drift*5)
            }
            for j in points.indices {
                let v = points[j], u = points[(j+1)%points.count]
                if j==0 {
                    let a = points.last!
                    c.move(to:.init(x:(a.x+v.x)/2,y:(a.y+v.y)/2))
                }
                c.addQuadCurve(to:.init(x:(u.x+v.x)/2,y:(u.y+v.y)/2),control:v)
            }
            c.closePath()
            c.setFillColor(f.s.p.color("9464B3"))
            c.fillPath()
        } else {
            for d in [-1.0,1.0] {
                let offset = d*f.s.s*tanh(f.s.c*4+1.7)
                let back = h.world(V(12*d,10,-2+offset*5))
                let tip = h.world(V(d*(solid ? 22:28),(solid ? 25:19)+offset*2,-5-f.fast*7+offset*10))
                f.s.span(back,tip,9,0.4,coat); f.bone(back,tip)
                for j in 0..<3 {
                    let n = Double(j)
                    if solid { h.taper((d*4,11,-2-n*4),(d*(5+n),20-n*2,-6-n*6),4.5,0.3,coat) }
                    else { h.taper((d*13,4-n*6,-3),(d*(27-n*2),6-n*8,-15-f.fast*4-3*sin(n+f.phase)*f.fast),6,0.4,coat) }
                }
                if !solid {
                    let click = f.tr.paw(d)+0.75*f.tr.grip+0.25*f.tr.brace
                    let lag = 3*sin(t*4+d)+5*f.fast*sin(f.phase+d)
                    let arc = offset*(18+3*cos(f.phase)*f.fast)
                    let lateral = d*(30-5*f.tr.grip)
                    let hand = h.center+V(lateral,-23+lag+20*click,4+click*15-arc*1.55+f.fast*2)
                    f.bone(h.center,hand)
                    f.s.add(hand,V(6.9,5.2,5),coat)
                    for j in [-1.0,0,1] {
                        let tip = hand+V(j*7,10+click*3-abs(j)*3,4+j*f.s.s*5)
                        f.s.span(hand+V(j*3,0,0),tip,2.8,0.68,coat)
                        f.bone(hand,tip)
                    }
                }
            }
        }
    }
    r.faceArt = { p,f in
        let turn = FaceTurn(f.head)
        let eye = solid ? "FF575E":"FFF6ED"
        turn.clipped(p) {
            let baseline = turn.baseline - (mist ? 5:4)
            for side in [-1.0,1.0] {
                let x = turn.x(side,mist ? 8.1:7.5)
                let w = turn.width(side)
                let open = 1-0.91*f.closed
                p.group(x,baseline,0,side*w,open) {
                    let c = p.c
                    let top = mist ? -7.2:-5.6
                    c.move(to:.init(x:-6.6,y:mist ? -2:1.3))
                    c.addQuadCurve(to:.init(x:6.3,y:top),control:.init(x:0.7,y:mist ? -4.0:-1.1))
                    c.addCurve(to:.init(x:-6.6,y:mist ? -2:1.3),
                               control1:.init(x:9.1,y:mist ? 8.2:5.5),
                               control2:.init(x:-5.2,y:mist ? 11.5:7.0))
                    c.closePath(); c.setFillColor(p.color(eye)); c.fillPath()
                    if open>0.4 {
                        p.oval(-0.7,mist ? 0.1:1.25,mist ? 0.85:1.02,mist ? 2.8:1.96,"281735")
                    }
                }
            }
            let x = turn.midline*0.71+9*turn.ease(91,131)
            let width = 1-0.35*turn.ease(25,92)
            let voice = f.a.action == .volume ? f.a.pulse:0
            p.group(x,baseline+(mist ? 6.4:5.4),0,width,1+0.25*voice) {
                if !solid && !mist {
                    // The notched upper and lower lips are part of Haunter's outline.
                    p.poly([(-14,-2),(-8,2),(-7,0.2),(-3,3),(-1,1),(2,3),(5,1),(6,2.3),(10,0.2),(10,1),(14,-2),(11,4),(6,6),(5,4.8),(1,7),(-2,5.5),(-4,6.5),(-7,4.5),(-8,5.5),(-12,2.7)],"F76C88")
                } else {
                    let c = p.c
                    let side = mist ? 11.7:14.5
                    c.move(to:.init(x:-side,y:-1.8))
                    c.addCurve(to:.init(x:side,y:-1.8),control1:.init(x:-7,y:3.1),control2:.init(x:7,y:3.1))
                    c.addCurve(to:.init(x:-side,y:-1.8),control1:.init(x:9.2,y:9.7),control2:.init(x:-9.2,y:9.7))
                    c.closePath(); c.clip()
                    p.oval(0,3.8,19,12,mist ? "D65E81":"FFF5E8")
                    if mist {
                        for d in [-1.0,1.0] { p.poly([(d*3.9,0),(d*6.5,5.85),(d*8.1,-0.5)],"FFF8F2") }
                    } else {
                        for j in -2...2 {
                            let u = Double(j)*4.55
                            p.line([(u,-1),(u*0.76,9)],edge,0.76)
                        }
                    }
                }
            }
        }
        if mist, let target = f.a.reach, target.amount>0.01 {
            // At profile the mouth disappears around the orb. Let the
            // tongue emerge from behind the nearest part of the lower rim.
            // The rear attachment uses the target vector, never the sign of
            // yaw, which flips abruptly at ±π.
            let center = f.s.project(f.head.center)
            let mx = turn.midline*0.71*turn.sign*f.head.size.x
            let my = (turn.baseline+5.65)*f.head.size.y
            let lip = SIMD2(mx*cos(turn.tilt)-my*sin(turn.tilt),mx*sin(turn.tilt)+my*cos(turn.tilt))
            let goal = SIMD2(target.x-center.x,target.y-center.y)
            let length = hypot(goal.x,goal.y)
            let behind = turn.ease(61,105)
            let rim = goal*(min(1,17.7/max(1,length)))
            let base = SIMD2(center.x,center.y)+lip*(1-behind)+rim*behind
            let t = target.amount
            let span = (SIMD2(target.x,target.y)-base)*t
            let tip = base+span
            // Both tangents advance toward the target. Bound the bend by
            // tongue length so a short tap can't fold back across the face.
            let d = hypot(span.x,span.y)
            let lift = min(0.32*d,5.8+sin(6*f.a.time)+2*f.tr.anticipation-2*f.tr.padPressure)
            let normal = SIMD2(-span.y,span.x)*(span.x/max(1,d*d)*lift)
            let control1 = base+span*0.30+normal
            let control2 = base+span*0.68+normal*0.81
            func pt(_ q:SIMD2<Double>)->Pt { (q.x,q.y) }
            p.curve(pt(base),pt(control1),pt(control2),pt(tip),"F56989",(7.7+1.9*f.tr.padPressure)*sqrt(t))
            if d>4 {
                let mid = (base+3*control1+3*control2+tip)/8
                p.curve(pt(base),pt((base+control1)/2),pt((base+2*control1+control2)/4),pt(mid),"C3446A",1.1*t)
            }
            let hold = Reach(x:tip.x,y:tip.y,amount:t)
            f.a.carry?.draw(p,coat:coat,tongue:hold)
        }
    }
    return Pal(id:["dex-092","dex-093","dex-094"][i],name:["Gastly","Haunter","Gengar"][i],family:"Gastly",stage:i+1,color:coat,power:"",draw:r.draw)
}
