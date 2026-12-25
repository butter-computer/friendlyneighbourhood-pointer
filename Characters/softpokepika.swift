import AppKit

let family_softpokepika:[Pal] = (0...2).map { i in
    let baby = i == 0, adult = i == 2
    let coat = ["FFDB49","FFCC22","F59432"][i], brown = "653328", ink = "241924"
    var r = PocketRig(fur:coat,under:["E9B82D","E8A11E","D86D24"][i],spark:"FFAE13")
    r.radius = [20,19,18][i]; r.tall = [17.8,16.7,16][i]
    r.quad = true; r.scale = [0.8,1,1.04][i]
    r.belly = [11.5,13.7,15][i]; r.paw = baby ? 4:4.6
    r.portrait = { p,f in PikaHead(f:f,stage:i).draw(p) }
    r.spread = [4.0,0.6,4.2][i]
    r.footOffset = [2.6,2.85,3.3][i]
    r.height = [17.6,19,21.5][i]
    r.spine = [9.5,12.5,12][i]
    r.stride = [0.85,1,1.09][i]
    r.details = { f in
        let a = f.a, b = f.body
        if adult {
            let visible = (1-f.fast)*(1-FaceTurn(b).ease(44,89))
            if visible>0.02 { b.oval(0,2,12,10*visible,11*visible,4*visible,"FFE3AA") }
        }
        if baby {
            let bib = (1-f.fast)*(1-FaceTurn(f.head).ease(58,90))
            if bib>0.02 {
                b.scene.polygon([(-10.0,11.0),(-8,5),(-4,6),(0,2),(4,6),(8,5),(10,11),(0,9)].map { b.world(V($0.0*bib,7+($0.1-7)*bib,10)) },ink)
            }
        } else {
            if f.s.c < -0.41 || f.fast>0.01 {
                let back = max((-f.s.c-0.41)*2.25,f.fast*min(1,max(0,1-f.s.c*1.55)))
                for j in [0.0,1.0] {
                    let z = j == 0 ? -12.8 : -10.9
                    let w = min(1,back)
                    if w>0.01 { b.taper((-5.7*w,4+j*5.7,z),(5.7*w,4+j*5.7,z),1.66*w,1.66*w,brown) }
                }
            }
        }
        // The blade swings out past the hip in front view, trails when running.
        let root = f.hip+V(0,0,-8)
        let bend = -(adult ? 1.38:1.05)*tanh(3.2*f.s.s+1.42)*f.s.c
        let away = V(sin(bend),0,-cos(bend))
        let tilt = -0.48*f.fast+0.14*sin(3*a.time)+0.16*f.fast*sin(f.phase-1.6)-0.26*f.tr.sit
        func pt(_ x:Double,_ y:Double)->V {
            root+away*(x*cos(tilt)-y*sin(tilt))+V(0,x*sin(tilt)+y*cos(tilt),0)
        }
        if adult {
            var prev = root
            for j in 1...16 {
                let q = Double(j)/16
                let ripple = 4.2*sin(4*a.time-4*q)+4.1*f.fast*sin(f.phase-4*q)
                let next = pt(35*q,13*q-8*sin(q*Double.pi*1.48)+ripple*q)
                f.s.span(prev,next,1.42,1.42,brown)
                if j%4 == 0 { f.bone(j==4 ? root:f.s.links.last?.1 ?? prev,next) }
                prev = next
            }
            f.s.polygon([prev,pt(30,34),pt(37,32),pt(35,49),pt(49,25),pt(41,27),pt(42,19)],"FFCF25")
            f.bone(prev,pt(35,49))
        } else if i == 1 {
            let k = min(1,abs(f.s.s)*1.6)
            let lateral = -tanh(3.7*f.s.s+1.32)*f.s.c
            let axis = V(lateral,0,-(0.44+0.56*k))
            let reach = (1-0.38*f.s.tuck)*0.94/max(1,hypot(axis.x,axis.z))
            let blade = [(0.0,1.7),(10.5,6),(7.8,13.0),(19.4,18),(14.4,29),(35.4,40),(41.4,24),(25.5,22),(29.6,13.4),(15.1,10),(17.2,2.3),(0.0,-2.6)]
            func end(_ x:Double, _ y:Double)->V {
                let angle = tilt-0.08
                return root+V(0,-2.4,0)+axis*(reach*(x*cos(angle)-y*sin(angle)))+V(0,(x*sin(angle)+y*cos(angle))*(1-0.32*f.s.tuck),0)
            }
            let tail = blade.map { end($0.0,$0.1) }
            f.s.polygon(tail,coat)
            let depth = f.s.shapes.last!.pos.z
            let foot = [tail[0],end(9,5.3),end(8,2.5),end(11.7,3.5),end(11.1,0.5),tail[11]]
            f.s.polygon(foot,brown,depth:depth+0.01)
            f.bone(root,tail[2]); f.bone(tail[2],tail[4]); f.bone(tail[4],tail[5])
        } else {
            let k = 0.60
            let coords:[Pt] = [(0,2),(11,5),(8,12),(19,16),(14,27),(37,39),(40,22),(26,21),(28,12),(16,9),(18,1),(0,-2)]
            let tail = coords.map { pt($0.0*k,$0.1*k) }
            f.s.polygon(tail,ink)
            f.s.span(root,pt(13*k,3*k),2.35,2.75,ink)
            f.bone(root,tail[2]); f.bone(tail[2],tail[4]); f.bone(tail[4],tail[5])
        }
    }
    return Pal(id:["dex-172","dex-025","dex-026"][i],name:["Pichu","Pikachu","Raichu"][i],family:"Pichu",stage:i+1,color:coat,power:"",draw:r.draw)
}

// The eye, cheek and muzzle share the head contour. Their tracks wrap around
// it as the head turns, so the far cheek leaves the face before the far eye.
private struct PikaHead {
    let f:PocketFrame
    let stage:Int
    var h:SoftPart { f.head }
    var yaw:Double { atan2(f.s.s,f.s.c)+h.yaw }
    var sign:Double { sin(yaw)<0 ? -1:1 }
    var degrees:Double { acos(min(1,max(-1,cos(yaw))))*180 / .pi }
    var center:V { f.s.project(h.center) }
    var tilt:Double { -h.roll*cos(yaw) - sin(yaw)*(h.pitch-0.10) }
    var yOffset:Double { f.s.faceDrop+1.4-10*(h.pitch-0.10) }
    let ink = "291C25"
    var yellow:String { ["FFDB49","FFCC22","F59432"][stage] }
    func ease(_ lo:Double,_ hi:Double)->Double {
        let t = max(0,min(1,(degrees-lo)/(hi-lo)))
        return t*t*(3-2*t)
    }
    // Tangent-continuous curves with keys every 30 degrees of yaw.
    func track(_ v:[Double])->Double {
        let t = min(degrees/30,Double(v.count-1))
        let j = Int(t), u = t-Double(j)
        func k(_ i:Int)->Double { v[max(0,min(v.count-1,i))] }
        let a = k(j), b = k(j+1)
        let m = j==0 ? b-a:(b-k(j-1))*0.5
        let n = (k(j+2)-a)*0.5
        return a+(b-a)*u*u*(3-2*u)+u*(1-u)*(m*(1-u)-n*u)
    }
    func cheekX(_ d:Double)->Double {
        d < 0 ? track([-12.7,-9.8,-5,0.6,15.9,40]):12.7 + 4.6*abs(sin(yaw)) + 8.0*ease(48,58)
    }
    func cheekPoint(_ side:Double)->Pt {
        let x = sign*min(17,cheekX(side*sign)), y = 5.2+yOffset
        return (center.x+x*cos(tilt)-y*sin(tilt),center.y+x*sin(tilt)+y*cos(tilt))
    }
    func draw(_ p:Pen) {
        let profile = abs(sin(yaw))
        let c = p.c
        p.group(center.x,center.y,tilt,sign,1) {
            // Ear tips follow the stride with a phase delay. Keep the rear
            // ear upright in profile, and lay both back when accelerating.
            for d in [1.0,-1.0] {
                let rear = d>0
                let x = (stage == 0 ? 10.8:9.9)*d*(1-0.51*profile) - 1.8*profile
                let y = -9.8 + (rear ? -1:1)*2*profile
                let flick = h.flick*0.21*d*sign+0.045*h.sway
                let rest = [0.78,0.49,0.57][stage]*d*(1-0.17*profile)-0.36*profile
                let sweep = rear ? -0.90:-1.32
                let speed = f.fast*(0.87+0.10*sin(f.phase-0.4*d))
                let angle = rest + (sweep-rest)*speed*profile + flick + d*(0.32*f.tr.asleep+0.22*f.leap)
                let len = (1-0.50*f.s.tuck)*(24.2+0.4*d*profile)*(1-0.28*f.fast*(1-profile))
                let tipX = x+len*sin(angle), tipY = y-len*cos(angle)
                func point(_ x:Double,_ y:Double)->V {
                    let dx = x*sign*cos(tilt)-y*sin(tilt)
                    let dy = y*cos(tilt)+x*sign*sin(tilt)
                    return h.center+V(dx*f.s.c+0.30*dy*f.s.s,-0.954*dy,dx*f.s.s-0.30*dy*f.s.c)
                }
                if f.a.bones { f.bone(point(x,y),point(tipX,tipY)) }
                p.group(x,y,angle,1,len/24) {
                    if stage == 0 {
                        let k = 1.18-0.18*profile
                        p.poly([(-4,4),(-9*k,-11),(0,-25),(9*k,-11),(4,4)],ink)
                        p.poly([(-3,3),(-5.6*k,-8.8),(5.6*k,-8.8),(3,3)],yellow)
                        return
                    }
                    if stage == 2 {
                        p.group(0,0,0,d,1) {
                            c.move(to:.init(x:-4,y:2))
                            c.addCurve(to:.init(x:4,y:-25),control1:.init(x:-12,y:-15),control2:.init(x:-3,y:-18))
                            c.addQuadCurve(to:.init(x:6,y:-10),control:.init(x:8,y:-17))
                            c.addQuadCurve(to:.init(x:12,y:-5),control:.init(x:5,y:-2))
                            c.addQuadCurve(to:.init(x:3,y:1),control:.init(x:8,y:1))
                            c.closePath()
                            c.setFillColor(p.color("653328"));c.fillPath()
                            let show = 1-ease(72,110)
                            if show>0.04 {
                                p.group(0,-10,0,show,1) {
                                    p.oval(0,0,3.55,6.45,"FFE579")
                                    p.poly([(-3.4,0),(2.9,-9.3),(3.25,0)],"FFE579")
                                }
                            }
                        }
                        return
                    }
                    c.move(to:.init(x:-3.7,y:3))
                    c.addCurve(to:.init(x:0,y:-24),control1:.init(x:-6.4,y:-7),control2:.init(x:-4.3,y:-18))
                    c.addCurve(to:.init(x:3.7,y:3),control1:.init(x:4.3,y:-18),control2:.init(x:6.4,y:-7))
                    c.closePath()
                    c.clip()
                    c.setFillColor(p.color(yellow))
                    c.fill(CGRect(x:-7,y:-25,width:14,height:30))
                    // The cap is clipped inside the same continuous silhouette.
                    p.poly([(-7,-25),(7,-25),(7,-14+d*1.6),(-7,-14-d*1.6)],ink)
                }
            }
            let path = CGMutablePath()
            path.move(to:.init(x:0,y:-17.4))
            path.addCurve(to:.init(x:17.7,y:-2),control1:.init(x:11.2,y:-17.4),control2:.init(x:16.4,y:-11.7))
            path.addCurve(to:.init(x:18.8+profile,y:6.5),control1:.init(x:18.2,y:1.5),control2:.init(x:20.6+profile,y:2.8))
            path.addCurve(to:.init(x:0,y:16.2),control1:.init(x:16.8,y:13.6),control2:.init(x:9.9,y:16.2))
            path.addCurve(to:.init(x:-19,y:6.5),control1:.init(x:-11,y:16.2),control2:.init(x:-17.2,y:13.6))
            path.addCurve(to:.init(x:-17.8,y:-2),control1:.init(x:-20.1,y:2.7),control2:.init(x:-18.4,y:0.9))
            path.addCurve(to:.init(x:0,y:-17.4),control1:.init(x:-16.4,y:-11.7),control2:.init(x:-11.2,y:-17.4))
            path.closeSubpath()
            c.addPath(path); c.setFillColor(p.color(yellow)); c.fillPath()
            if degrees >= 130 { return }
            c.addPath(path); c.clip()
            p.group(0,yOffset) {
                let closed = f.closed
                for side in [-1.0,1.0] {
                    let near = side<0
                    if !near && degrees>65 { continue }
                    let eye = near ? track([-8.5,-4.8,1.1,8.1,22.8,25]):8.5+6.9*abs(sin(yaw))+10*ease(49,60)
                    let width = near ? 1-0.18*ease(77,114):1-0.38*ease(20,58)
                    let redness = near ? 1-0.21*ease(88,125):1-0.35*ease(0,43)
                    p.oval(cheekX(side),5.2,4.0*redness,3.85,["FF625D","F13F32","FFDF46"][stage])
                    let rx = 3.12*width, ry = 3.8-3.17*closed
                    let y = -1.3
                    p.oval(eye,y,rx,ry,ink)
                    if closed<0.67 { p.dot(eye-0.72*sign*width,y-1.28,1.03*width*(1-closed),"FFFEF4") }
                }
                let x = track([0,5.3,10.7,17.4,27])
                p.oval(x,1.1,1.25,0.88,ink)
                let smile = x-1.15*profile, k = 1-0.62*ease(37,85)
                if f.a.action == .volume {
                    p.oval(smile,5,2.6,0.8+3*f.a.pulse,"A32A40")
                } else {
                    p.curve((smile-3.3,4.3),(smile-2.7,5.3),(smile-1.2,5.4),(smile,4.2),ink,0.92)
                    p.curve((smile,4.2),(smile+1.1*k,5.4),(smile+2.6*k,5.3),(smile+3.3*k,4.3),ink,0.92)
                }
            }
        }
    }
}
