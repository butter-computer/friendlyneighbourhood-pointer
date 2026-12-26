import AppKit

// Compact bipeds. The forelimbs reach the floor in a sprint on species that
// switch to bounding. Both stances sample the same continuous stride clock.
struct PocketFrame {
    let head,body:SoftPart
    let hip:V
    let tr:Travel
    let leap,closed:Double
    var s:Scene { head.scene }
    var a:Pose { head.a }
    var fast:Double { tr.fast * tr.weight }
    var phase:Double { tr.cycle * 2 * .pi }
    func bone(_ a:V,_ b:V) { if head.a.bones { s.links.append((a,b)) } }
    func face(_ side:Double)->Double {
        let q = atan2(s.s,s.c)+head.yaw
        let n = min(1,max(0,(0.83*cos(q)-0.55*side*sin(q)-0.12)/0.38))
        return n*n*(3-2*n)
    }
    func eye(_ side:Double,_ x:Double = 8.2,_ y:Double = 0.4,_ z:Double = 14.2,_ r:Double = 3.3,_ ink:String = "201725",_ glint:Bool = true) {
        let w = face(side)
        guard w>0.025 else { return }
        let h = (r*1.16*(1-closed)+0.65*closed)*sqrt(w)
        head.oval(side*x,y,z,r*w,h,1.8*w,ink)
        if glint && h>2 { head.ball(side*x-0.64,y+h*0.42,z+0.85,r*0.31*w,"FFFCED") }
    }
}

struct PocketRig {
    var fur:String, under:String, spark:String
    var radius = 18.0, tall = 16.4, belly = 13.0, height = 17.0, spine = 11.0
    var headRise = 13.0, paw = 4.6, hand = 4.1, stride = 1.0, scale = 1.0
    var stance = 0.0, spread = 0.0
    var quad = false, hover = 0.0, arms = true, legs = true, gait = Gait.bound
    var faceArt:((Pen,PocketFrame)->Void)?
    var spring = 0.0, balance = 0.0
    var portrait:((Pen,PocketFrame)->Void)?
    var footOffset = 0.0
    var handColor:String?
    var handArt:((PocketFrame,Double,V,V,V)->Void)?
    var details:(PocketFrame)->Void = {_ in}
    var special:(Pen,PocketFrame)->Void = {_,_ in}
    func draw(_ p:Pen,_ a:Pose) {
        p.group(0,31*(1-scale),0,scale,scale) { pose(p,a) }
    }
    private func pose(_ p:Pen,_ a:Pose) {
        let t = a.travel ?? Travel.preview(a)
        let g = Gesture(a,t)
        let act = a.action, u = a.u, wave = a.phase, time = a.time
        let phase = t.cycle * 2 * Double.pi, run = t.fast*t.weight
        let quadWeight = quad ? run : 0
        let press = t.press
        let sleep = t.asleep, rest = t.sit
        let turn = atan2(a.dx,a.dy)*(1-rest)
        let direction = turn + g.spin + 0.15*g.sway
        // A hovering orb has no spine to act as a pivot. Keep the
        // face, mist and body on the same axle through the orb itself.
        let orb = hover>0 && act == .scroll
        let scene = Scene(p,direction,orb ? nil:a)
        let yaw = atan2(scene.s,scene.c)
        scene.soften(t)
        let tuck = hover>0 ? 0:scene.tuck
        func window(_ lo:Double,_ hi:Double)->Double {
            guard u>lo && u<hi else { return 0 }
            return pow(sin(.pi*(u-lo)/(hi-lo)),2)
        }
        let power = act == .special
        let leap = power ? window(0.13,0.84):0
        let compression = power ? window(0,0.13)+window(0.84,1):0
        let lift = 8*g.skip+2.4*g.nod + leap*10 + 6*g.release + (act == .wake ? 5*a.pulse:0)
        let recline = orb ? 0:g.rest
        let bodyFloat = hover*(1-rest)*(1+0.22*sin(time*3.8))
        let breath = 0.75*sin(time*(2.64-sleep*0.92))
        let impact = -cos(2*phase-1.4)
        let floatPulse = sin(phase-0.85)*t.weight*1.75
        let bounce = hover > 0 ? floatPulse : impact*t.weight*(1.1+run*1.3)*(1-quadWeight)+spring*run*(1+impact)
        let arch = cos(phase-2.36)*quadWeight
        let lean = run*(quad ? 10:4) + t.settling*2
        let load = 2.2*g.brace+3*g.hold+1.7*g.pull+2.1*g.fall
        let base = lift-load+bodyFloat+breath-2.2*t.settling-3*compression
        let hipY = height+base+bounce+(belly-height)*rest+quadWeight*(4.9-3.5*sin(phase))
        let hip = V(-1.75*g.sway-t.bank*2+sin(phase)*t.weight,hipY,-lean-arch-4*g.pull-2*g.hold)
        let rise = -5*tuck+spine*(1-0.82*recline-quadWeight)-press*1.5+3*g.stretch-1.4*g.hold
        let fore = 2.0+lean*(quad ? 2.14:1.35)+recline*6+6*g.pull+5*g.hold-3*g.stretch
        let chest = hip+V(4*g.sway+t.bank*3,rise+0.36*breath+quadWeight*3*sin(phase)+arch,fore+3*arch)
        let body = SoftPart(a:a,scene:scene,center:hip,size:V(repeating:1),yaw:0,pitch:atan2(chest.y-hip.y,fore)-Double.pi/2,roll:0)
        let headY = -2.4*tuck+headRise*(1-recline)+recline*max(0,tall-belly)-run*1.5-quadWeight*2.4
        let neck = chest+V(2*g.sway+t.bank*3,headY-0.4*bounce+0.8*breath-g.pull,2+lean*0.72+recline*8+t.extensionPhase*1.8-balance*(1+run))
        let tilt = 0.1*g.listen-0.25*g.sway+0.14*g.fall+0.05*sin(time*2.7)-t.lean*0.14-0.24*sleep+0.045*press*sin(yaw)
        let look = a.gaze.x+0.32*g.listen+0.18*g.sway+0.095*sin(1.8*time)*(1-t.weight)+0.19*t.turnLag+0.42*sleep+0.055*(t.taps.y-t.taps.x)
        let pitch = a.gaze.y+0.11+(orb ? 0.24*g.rest:0)-0.21*tuck+g.look+0.04*breath+0.09*arch+leap*0.14+0.1*g.nod
        let head = SoftPart(a:a,scene:scene,center:neck,size:V(radius/18,tall/17,radius/18),yaw:look,pitch:pitch,roll:tilt)
        let blink = max(0,1-abs(time.truncatingRemainder(dividingBy:3.52)-2.11)*12)
        let closed = max(sleep,blink,tuck,g.fall,act == .gentle ? a.pulse:0)
        let f = PocketFrame(head:head,body:body,hip:hip,tr:t,leap:leap,closed:closed)
        scene.support(hip,belly)
        scene.support(chest,belly*0.8)
        scene.support(neck,radius*0.98)
        f.bone(hip,chest); f.bone(chest,neck)
        scene.skin(hip,chest,belly,belly*0.8,fur)
        scene.skin(chest,neck,belly*0.72,radius*0.6,fur)
        scene.crown(neck,radius*0.86,tall*0.91,fur)
        if portrait == nil { head.oval(0,0,0,18,17,16,fur) }
        var carried = a.carry
        carried?.orient(scene.s,scene.c,depth:13,height:14.5)
        for side in [-1.0,1.0] {
            let ink = fur
            let footstep = (quad ? gait:Gait.trot).foot(t,false,side)
            let measured = t.groundCycle>0
            let root = hip+V(side*belly*0.57,0,0)
            var foot = V(side*(belly*0.65+rest*3+stance)+footstep.lateral,paw*0.79+lift+footstep.y*0.84,footstep.z*(measured ? 1:stride*(1+quadWeight*0.24))+rest*10)
            foot += V(0,bodyFloat*0.5+leap*2,-quadWeight*13-leap*5)
            foot.z += footOffset*side*scene.s*(1-t.weight)*(1-rest)
            foot.z -= spring*run*1.5+3*g.pull+2*g.release
            if legs {
                foot += (hip+V(side*6.4,-6.4,7.2)-foot)*tuck
                foot += V(side*2*g.skip,3*side*g.kick,-4*g.skip+4*side*g.kick)
                scene.support(foot,paw)
                let diff = foot-root
                let d = max(0.01,hypot(diff.y,diff.z))
                let bend = min(7.2,sqrt(max(0,pow(height*0.52,2)-0.25*d*d)))
                let knee = root+diff*0.5+V(0,diff.z,-diff.y)*(bend/d)
                let toe = foot+V(side*1.35,-footstep.toe*1.2,paw*1.07)
                f.bone(root,knee); f.bone(knee,foot); f.bone(foot,toe)
                scene.skin(root,knee,paw*1.6,paw*1.16,ink)
                scene.skin(knee,foot,paw*1.16,paw*0.76,ink)
                scene.skin(foot,toe,paw*0.79,paw*0.72,ink)
            }
            guard arms else { continue }
            let joint = chest+V(side*belly*0.66,-0.5-(spring>0 ? 2.7:0),0)
            let sweep = -footstep.z*(measured ? 0.64:0.84+0.14*spring)
            let swing = 0.74*cos(phase+0.69)*t.weight
            let down = min(10.5,spine*0.78+2)
            var palm = joint+V(side*(3.0+leap*7+spread),-down+abs(sweep)*0.56+leap*14,7+sweep+side*swing)
            if spring>0 {
                // Short arms sweep below the cheeks instead of through them.
                palm.y -= (abs(sweep)*0.56+0.8)*t.weight
                palm.z -= 3.4*run
            }
            let step = gait.foot(t,true,side)
            let sprint = V(side*belly*0.54+step.lateral,hand+step.y*0.81+lift,14.5+step.z*(measured ? 1:stride*1.25))
            palm += (sprint-palm)*quadWeight
            let relaxed = (1-t.weight)*(1-leap)
            palm += V(-side*4,1,4)*relaxed
            palm += (joint+V(side*10,12,5)-palm)*g.stretch
            palm += (joint+V(side*6,-5,17)-palm)*g.hold
            palm += (joint+V(side*4,-5+g.breath,17+5*g.pull)-palm)*t.grip
            palm += V(side*7,6,-6)*g.release
            palm += (chest+V(side*5,-2,10)-palm)*tuck
            palm += V(side*7,8,3)*g.skip
            if g.wave>0 && side != (a.reach?.side ?? 1) {
                palm += (joint+V(side*20,act == .both ? 10:-1,4)-palm)*g.wave
            }
            if let target = a.typing?.pad(side) ?? a.reach, target.side == side {
                palm = scene.reach(palm,target,hand)
                scene.contactPad(palm,target,hand,t.padPressure,fur)
            } else if let page = carried, side == -page.side {
                palm = scene.grip(palm,page)
                let actual = scene.project(palm)
                carried?.attach(actual.x,actual.y)
            }
            let elbow = joint+(palm-joint)*0.5+V(side*1.85,-2.8*(1-quadWeight),-3.3)*(1-0.55*relaxed)
            f.bone(joint,elbow); f.bone(elbow,palm)
            let arm = fur
            scene.skin(joint,elbow,hand*1.08,hand,arm)
            scene.skin(elbow,palm,hand,hand*0.91,arm)
            handArt?(f,side,joint,elbow,palm)
        }
        func paint() {
            details(f)
            if faceArt == nil && portrait == nil && act == .volume && scene.c>0.4 { head.oval(0,-6,16.7,2.1,3.7*a.pulse+0.1,1,"B03758") }

            p.group {
                if let portrait {
                    scene.render(layerAt:scene.project(neck).z+5) { portrait(p,f) }
                } else if let faceArt {
                    scene.render(layerAt:scene.project(neck).z+20) { faceArt(p,f) }
                } else { scene.render() }
                if arms { carried?.draw(p,coat:handColor ?? fur) }
                if a.bones { scene.skeleton() }
            }
        }
        if orb {
            let pivot = scene.project(neck)
            p.group(pivot.x,pivot.y+7*g.rest,a.phase) {
                p.group(-pivot.x,-pivot.y) { paint() }
            }
        } else {
            scene.onFloor(hover>0 ? height+hover+spine+headRise:height+spine*0.6,hover:hover>0,paint)
        }
        if !a.effects { return }
        if power { special(p,f) }
        if act == .sleep {
            let y = -8+sin(time*2)*3
            p.line([(21,y),(28,y),(21,y+7),(28,y+7)],under,2.3)
        }
        if [.loading,.dizzy,.gentle].contains(act) {
            for i in 0..<6 {
                let w = wave+Double(i)*Double.pi/3
                let x = cos(w)*31, y = -42+sin(w)*10
                if act == .loading { p.dot(x,y,1+Double(i)*0.48,spark) }
                else { p.star(x,y,a.pulse*4.8,spark) }
            }
        }
    }
}
