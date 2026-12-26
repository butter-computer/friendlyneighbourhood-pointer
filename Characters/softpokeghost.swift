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
            if mist { return }
            let x = turn.midline*0.71+9*turn.ease(91,131)
            let width = 1-0.35*turn.ease(25,92)
            let voice = f.a.action == .volume ? f.a.pulse:0
            p.group(x,baseline+5.4,0,width,1+0.25*voice) {
                if !solid {
                    // The notched upper and lower lips are part of Haunter's outline.
                    p.poly([(-14,-2),(-8,2),(-7,0.2),(-3,3),(-1,1),(2,3),(5,1),(6,2.3),(10,0.2),(10,1),(14,-2),(11,4),(6,6),(5,4.8),(1,7),(-2,5.5),(-4,6.5),(-7,4.5),(-8,5.5),(-12,2.7)],"F76C88")
                } else {
                    let c = p.c
                    let side = 14.5
                    c.move(to:.init(x:-side,y:-1.8))
                    c.addCurve(to:.init(x:side,y:-1.8),control1:.init(x:-7,y:3.1),control2:.init(x:7,y:3.1))
                    c.addCurve(to:.init(x:-side,y:-1.8),control1:.init(x:9.2,y:9.7),control2:.init(x:-9.2,y:9.7))
                    c.closePath(); c.clip()
                    p.oval(0,3.8,19,12,"FFF5E8")
                    for j in -2...2 {
                        let u = Double(j)*4.55
                        p.line([(u,-1),(u*0.76,9)],edge,0.76)
                    }
                }
            }
        }
        if mist { gastlyMouth(p,f,turn,coat) }
    }
    return Pal(id:["dex-092","dex-093","dex-094"][i],name:["Gastly","Haunter","Gengar"][i],family:"Gastly",stage:i+1,color:coat,power:"",draw:r.draw)
}

// The jaw, the tongue root and both fangs share a single local mouth frame.
private func gastlyMouth(_ p:Pen,_ f:PocketFrame,_ turn:FaceTurn,_ coat:String) {
    let c=p.c
    let reach=f.a.reach
    let amount=reach?.amount ?? 0
    func smooth(_ v:Double)->Double { let u=max(0,min(1,v)); return u*u*(3-2*u) }
    let open=smooth(amount*2.8)
    let x=turn.midline*0.71+9*turn.ease(91,131)
    let y=turn.baseline+1.4
    let width=1-0.35*turn.ease(25,92)
    let height=1+0.25*(f.a.action == .volume ? f.a.pulse:0)
    func inside(_ art:()->Void) {
        turn.clipped(p) {
            p.group(x,y,0,width,height) {
                let jaw=9.7+2.35*open
                c.move(to:.init(x:-11.7,y:-1.8))
                c.addCurve(to:.init(x:11.7,y:-1.8),control1:.init(x:-7,y:3.1),control2:.init(x:7,y:3.1))
                c.addCurve(to:.init(x:-11.7,y:-1.8),control1:.init(x:9.2,y:jaw),control2:.init(x:-9.2,y:jaw))
                c.closePath(); c.clip()
                art()
            }
        }
    }
    inside {
        p.oval(0,3.8,19,12,"D65E81")
        p.alpha(open) { p.oval(0,3.8,19,12,"842948") }
    }
    var grip:Reach?
    if let target=reach, amount>0.001 {
        let center=f.s.project(f.head.center)
        let origin=SIMD2(center.x,center.y)
        let size=f.head.size
        let down=SIMD2(-sin(turn.tilt),cos(turn.tilt))
        let right=SIMD2(down.y,-down.x)
        let goal=SIMD2(target.x,target.y)
        let axis=goal-origin
        let distance=hypot(axis.x,axis.y)
        let lip=origin+right*(x*turn.sign*size.x)+down*((y+5.45*height)*size.y)
        // At the far cheek the tongue disappears behind the orb. Its hidden
        // root follows the target continuously across the rear-facing seam.
        let behind=turn.ease(82,119)
        let rim=origin+axis*min(1,15.1/max(1,distance))
        let root=lip+(rim-lip)*behind
        let extensionTime=amount*smooth(amount*3.5)
        let tip=root+(goal-root)*extensionTime
        p.group {
            if turn.angle>71 {
                // Match the head's projected ellipse. Reveal the visible
                // length progressively instead of drawing a cap on its back.
                let hide=turn.ease(71,111)
                let rx=hypot(18*f.s.c,16*f.s.s)*size.x*hide
                let ry=hypot(0.954*17*size.y,0.3*hypot(18*f.s.s,16*f.s.c)*size.x)*hide
                c.addRect(CGRect(x:-100,y:-100,width:200,height:200))
                c.addEllipse(in:CGRect(x:center.x-rx,y:center.y-ry,width:2*rx,height:2*ry))
                c.clip(using:.evenOdd)
            }
            tongue(p,root,tip,right,width*size.x,open,amount,f)
        }
        grip=Reach(x:tip.x,y:tip.y,amount:amount)
    }
    inside {
        for d in [-1.0,1.0] { p.poly([(d*3.9,0),(d*6.5,5.85),(d*8.1,-0.5)],"FFF8F2") }
    }
    if let grip { f.a.carry?.draw(p,coat:coat,tongue:grip) }
}

// A single contour from the inside of the mouth to the contact pad. The root
// grows first, the free end unfurls, then flattens slightly on contact.
private func tongue(_ p:Pen,_ root:SIMD2<Double>,_ tip:SIMD2<Double>,_ right:SIMD2<Double>,
                    _ width:Double,_ open:Double,_ amount:Double,_ f:PocketFrame) {
    typealias Point=SIMD2<Double>
    func xy(_ v:Point)->CGPoint { .init(x:v.x,y:v.y) }
    let c=p.c
    let span=tip-root, length=hypot(span.x,span.y)
    let dir=span/max(0.001,length)
    let pressure=f.tr.padPressure
    let tangent=Point(dir.y,-dir.x)
    let base=right*(5.15*width*open)
    let bend=min(0.28*length,5.25+0.7*sin(6*f.a.time)-pressure)
    let flex = -tangent*(bend*dir.x)
    let a=root+span*0.26+flex
    let b=root+span*0.64+flex*0.93
    let end=tip-b
    let forward=end/max(0.001,hypot(end.x,end.y))
    let pad=Point(forward.y,-forward.x)
    let radius=(3.55+0.75*pressure)*sqrt(amount)
    let edge=pad*radius
    let cap=forward*(radius*(1.02-0.14*pressure))
    let crown=Point(right.y,-right.x)*(2.45*open)
    let k=0.55228475
    c.move(to:xy(root-base))
    c.addCurve(to:xy(tip-edge),control1:xy(a-base),control2:xy(b-edge))
    c.addCurve(to:xy(tip+cap),control1:xy(tip-edge+cap*k),control2:xy(tip+cap-edge*k))
    c.addCurve(to:xy(tip+edge),control1:xy(tip+cap+edge*k),control2:xy(tip+edge+cap*k))
    c.addCurve(to:xy(root+base),control1:xy(b+edge),control2:xy(a+base))
    c.addCurve(to:xy(root+crown),control1:xy(root+base+crown*k),control2:xy(root+crown+base*k))
    c.addCurve(to:xy(root-base),control1:xy(root+crown-base*k),control2:xy(root-base+crown*k))
    c.closePath()
    guard let outline=c.path else {return}
    c.setFillColor(p.color("F56989")); c.fillPath()
    // The crease narrows to nothing before the tip.
    let mid=(root+3*a+3*b+tip)/8
    let crease=right*(0.68*open)
    c.saveGState(); c.addPath(outline); c.clip()
    c.move(to:xy(root-crease))
    c.addQuadCurve(to:xy(mid),control:xy((root+a)/2-crease))
    c.addQuadCurve(to:xy(root+crease),control:xy((root+a)/2+crease))
    c.closePath()
    c.setFillColor(p.color("CE4068")); c.fillPath()
    c.restoreGState()
}
