import AppKit

// Upright counterpart of SoftRig. The torso pivots at the hips, and both
// ankles follow the same ground trajectory as the four-footed silhouettes.
struct StarterRig {
    let gait:Gait
    let skin:String, shade:String, accent:String
    let radius:Double, leg:Double, torso:Double, head:Double
    var headY = 0.91, reach = 1.0, arm = 4.5, paw = 5.1, bounce = 1.0
    var smile = false
    var gaze = 1.0, brow = 0.0, snout = 5.0
    var portrait:((Pen,SoftPart)->Void)?
    var headArt:(SoftPart)->Void = {_ in}
    var bodyArt:(SoftPart)->Void = {_ in}
    var power:(Pen,Pose,SoftPart)->Void = {_,_,_ in}

    func draw(_ p:Pen,_ a:Pose) {
        let travel = a.travel ?? .preview(a)
        let g = Gesture(a,travel)
        let k = a.action, u = a.u, w = a.phase
        let move = travel.weight, run = move*travel.fast
        let sit = travel.sit, sleep = travel.asleep
        let press = travel.press
        let happy = k == .gentle ? a.pulse:0
        let cast = k == .special ? a.pulse:0
        let roll = k == .scroll || k == .dizzy
        let turn = w-sin(w)
        let yaw = atan2(a.dx,a.dy)*(1-0.82*press)*(1-0.72*sit)*(1-0.82*cast) + (k == .gentle ? turn:0)
        let scene = Scene(p,yaw)
        let phase = 2*Double.pi*travel.cycle
        let inhale = sin(a.time*(2.6-sleep*0.82))
        let bouncePhase = -cos(2*phase-3.7+1.19*travel.fast)
        let bob = bounce*(move+run*1.35)*bouncePhase
        let sway = move*1.46*sin(phase)-travel.bank*1.6
        let leap = k == .special ? pow(sin(.pi*max(0,min(1,(u-0.14)/0.64))),2):0
        let crouch = k == .special ? pow(sin(.pi*max(0,(u<0.14 ? u/0.14:(u-0.78)/0.22))),2):0
        let jump = leap*9 + g.release*6 + (k == .wake ? a.pulse*5:0) + happy*4
        let lower = 3*g.hold+2*g.pull+2*g.fall+3*crouch+2.5*travel.settling+press*1.5
        let height = leg+(radius-0.5-leg)*sit+bob+jump-lower+0.46*inhale + (3.2+run)*(1-sit)
        let hip = V(sway,height,-3-3*run-4*g.pull)
        let bend = -0.15-0.41*run-0.14*travel.settling-0.76*g.rest+0.14*cast+0.19*g.stretch-0.28*g.hold-0.24*g.pull
        let body = SoftPart(a:a,scene:scene,center:hip,size:V(repeating:1),
                            yaw:0.11*move*cos(phase),pitch:bend,roll:-0.15*travel.bank)
        let chest = body.world(V(0,torso+0.56*inhale,0))
        scene.skin(hip,chest,radius,radius*0.8,skin)
        bodyArt(body)
        let lift = head*0.71+0.9+0.5*inhale-0.43*bob-3*run
        let neck = V(travel.bank*3.5, lift-g.rest*(head*0.71+5),snout+run*6.5+4*g.rest+travel.extensionPhase)
        let center = chest+neck
        scene.skin(chest,center,radius*0.72,head*0.61,skin)
        if a.bones { scene.links += [(hip,chest),(chest,center)] }
        let look = 0.09*sin(a.time*1.7)*(1-move)+0.3*travel.bank+0.04*move*sin(phase)
        let pitch = 0.15+g.look+inhale*0.05+cast*0.18-0.2*sleep+0.08*run*bouncePhase
        let tilt = 0.05*sin(2.3*a.time)-0.22*travel.bank+0.34*sleep+0.23*happy*sin(2*w)
        let face = SoftPart(a:a,scene:scene,center:center,size:V(head/18,head*headY/17,head/18),
                            yaw:look,pitch:pitch,roll:tilt)
        scene.crown(center,head*0.86,head*headY*0.9,skin)
        if portrait == nil { face.oval(0,0,0,18,17,16,skin) }
        headArt(face)
        let blink = max(0,1-abs(a.time.truncatingRemainder(dividingBy:3.65)-2.85)*11)
        let closed = max(blink,sleep,happy)
        for side in [-1.0,1.0] {
            limbs(side,body,chest,travel,g,jump,cast)
        }
        if portrait == nil && k == .volume { face.oval(0,-7,18.5,3,0.4+3.6*a.pulse,2,"A23B48") }

        p.group(0,0,roll ? g.spin:0) {
            scene.render(layerAt:scene.project(center).z+head*0.91) {
                if let portrait { portrait(p,face) } else { expression(face,yaw+look,closed) }
            }
            if a.bones { scene.skeleton() }
        }
        if !a.effects { return }
        if k == .special { power(p,a,body) }
        if k == .loading || k == .dizzy || k == .gentle {
            for j in 0..<6 {
                let theta = w+Double(j)*Double.pi/3
                let x = cos(theta)*31, y = -50+8*sin(theta)
                if k == .loading { p.dot(x,y,1+Double(j)*0.47,accent) }
                else { p.star(x,y,(k == .dizzy ? 6:4)*a.pulse,accent) }
            }
        }
        if k == .sleep {
            let y = -20+3*inhale
            p.line([(23,y),(30,y),(23,y+7),(30,y+7)],shade,2.4)
        }
    }

    // Keep both lids, pupils and highlights on the same head plane. The eyes
    // travel along the face, then pass behind the cranium at the silhouette.
    private func expression(_ h:SoftPart,_ angle:Double,_ closed:Double) {
        let degrees = acos(max(-1,min(1,cos(angle))))*180 / Double.pi
        guard degrees<115 else { return }
        let p = h.scene.p, c = p.c, center = h.scene.project(h.center)
        let direction = sin(angle)<0 ? -1.0:1.0
        let profile = abs(sin(angle))
        func ease(_ lo:Double,_ hi:Double) -> Double {
            let u = max(0,min(1,(degrees-lo)/(hi-lo)))
            return u*u*(3-2*u)
        }
        let roll = -h.roll*cos(angle)-sin(angle)*(h.pitch-0.13)
        let halfWidth = hypot(h.scene.c*18,h.scene.s*16)
        let y = 2.1-gaze-11*(h.pitch-0.15)-0.8*profile
        let ink = "191725"
        p.group(center.x,center.y,0,direction*h.size.x,h.size.y) {
            c.addEllipse(in:CGRect(x:-halfWidth+0.25,y:-16.7,width:halfWidth*2-0.5,height:33.4))
            c.clip()
            p.group(0,0,roll*direction) {
                for side in [-1.0,1.0] {
                    let near = side<0
                    let visibility = near ? 1-ease(102,115):1-ease(53,63)
                    if visibility < 0.01 { continue }
                    let nearX = -8.7+0.17*degrees+2.2*ease(46,95)
                    let farX = 8.7+6.0*profile
                    let x = min(halfWidth-3.8,near ? nearX:farX)
                    let width = near ? 1-0.13*ease(65,103):1-0.26*ease(15,52)
                    let rx = 3.52*width, ry = 4.42-3.6*closed
                    p.group(x,y) {
                        c.setAlpha(visibility)
                        if brow>0 && closed<0.7 {
                            // Cut the lid out of the iris instead of adding a
                            // fur-colored stroke which can escape the face.
                            c.move(to:.init(x:-6,y:-3+side*2))
                            c.addLine(to:.init(x:6,y:-3-side*2))
                            c.addLine(to:.init(x:6,y:6))
                            c.addLine(to:.init(x:-6,y:6))
                            c.closePath()
                            c.clip()
                        }
                        p.oval(0,0,rx,ry,ink)
                        if closed<0.59 {
                            p.dot(-0.8*direction*width,-1.35,0.93*width*(1-closed),"FFF9DF")
                        }
                    }
                }
                if smile && h.a.action != .volume {
                    let x = 13.2*profile
                    c.setAlpha(1-ease(52,72))
                    let lip = y+7.4
                    p.curve((x-3.8,lip-0.7),(x-2,lip+1.4),(x+1.7,lip+1.4),(x+3.8,lip-0.7),ink,1.09)
                }
            }
        }
    }

    private func limbs(_ sign:Double,_ body:SoftPart,_ chest:V,_ t:Travel,_ g:Gesture,
                       _ jump:Double,_ cast:Double) {
        let scene = body.scene
        let ink = skin
        let hip = body.center+V(sign*radius*0.61,0,0)
        let step = gait.foot(t,false,sign)
        let run = t.weight*t.fast
        let offset = sign*scene.s*4.8*(1-t.weight)
        let stride = step.z*reach*(1.15+0.22*run)
        let ankle = V(sign*(radius*0.67+1), paw+jump+0.87*step.y,
                      -2+stride+offset+t.sit*12-cast*3-3*g.pull-3*g.release)
        let delta = ankle-hip
        let d = max(0.01,hypot(delta.y,delta.z))
        let bend = sqrt(max(0,pow((leg+3.2-paw)*0.565,2)-0.25*d*d))
        let knee = hip+delta*0.5+V(0,delta.z,-delta.y)*(bend/d)
        let toe = ankle+V(sign*0.8, -0.6-1.7*step.toe,paw*(0.94-0.28*step.toe))
        scene.skin(hip,knee,1.47*paw,paw,ink)
        scene.skin(knee,ankle,paw,0.78*paw,ink)
        scene.skin(ankle,toe,paw*0.86,paw*0.89,ink)
        let tap = t.paw(sign)
        let root = chest+V(sign*radius*0.64,0,0)
        let swing = -step.z*1.34
        let raise = 0.34*abs(swing)+tap*17+cast*10+7*t.grip
        var hand = root+V(sign*(9+8*tap+4*cast), -12+raise,9+swing+7*t.grip+3*tap)
        hand += (root+V(sign*13,14,3)-hand)*g.stretch
        hand += (root+V(sign*6,-6,19)-hand)*g.hold
        hand += (root+V(sign*5,-4+g.breath,17+6*g.pull)-hand)*t.grip
        hand += V(6*sign,7,-6)*g.release
        let elbow = (root+hand)*0.5+V(sign*1.55,-1.6,-2.2-1.5*t.fast)
        let armInk = skin
        scene.skin(root,elbow,arm*1.05,arm*0.9,armInk)
        scene.skin(elbow,hand,arm*0.9,arm,armInk)
        if body.a.effects && tap>0.06 {
            let q = scene.project(hand)
            scene.p.star(q.x+sign*8,q.y-3,6*tap,accent)
        }
        if body.a.bones {
            scene.links += [(body.center,hip),(hip,knee),(knee,ankle),(ankle,toe),
                            (chest,root),(root,elbow),(elbow,hand)]
        }
    }
}
