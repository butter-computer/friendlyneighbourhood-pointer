import AppKit

typealias V = SIMD3<Double>
private typealias XYZ = (Double,Double,Double)
private func vector(_ p:XYZ)->V { V(p.0,p.1,p.2) }
private func magnitude(_ v:V)->Double { sqrt(v.x*v.x+v.y*v.y+v.z*v.z) }
private func cap(_ f:Double)->Double { max(0,min(1,f)) }
private func smooth(_ f:Double)->Double { let u = cap(f); return u*u*(3-2*u) }

final class Scene {
    let p:Pen
    let s,c:Double
    struct Shape {
        let pos:V
        let radii:V
        let color:String
        let end:V?
        let tip:Double
        var points:[Pt]? = nil
    }
    var shapes:[Shape] = []
    var contour:String?
    private var surface:[Shape] = []
    func skin(_ a:V,_ b:V,_ start:Double,_ end:Double,_ color:String) {
        surface.append(Shape(pos:project(a),radii:V(repeating:start),color:color,end:project(b),tip:end))
    }
    func crown(_ v:V,_ rx:Double,_ ry:Double,_ color:String) {
        surface.append(Shape(pos:project(v),radii:V(rx,ry,0),color:color,end:nil,tip:0))
    }
    var links:[(V,V)] = []
    func skeleton() {
        for (from,to) in links {
            let x = project(from), y = project(to)
            p.line([(x.x,x.y),(y.x,y.y)],"172339",2.0)
            p.line([(x.x,x.y),(y.x,y.y)],"70F7E9",1.1)
        }
        for (from,to) in links {
            for v in [project(from),project(to)] {
                p.dot(v.x,v.y,1.6,"FFFDBE","182434",0.5)
            }
        }
    }
    private let elevation, horizontal, bank:Double
    private let floorAxis: V
    private let roll:FloorRoll?
    private var bottom = Double.infinity
    var faceDrop:Double { 8.0*(elevation-0.30) }
    var tuck:Double { roll?.tuck ?? 0 }
    init(_ pen:Pen,_ angle:Double,_ pose:Pose? = nil) {
        p = pen
        if let pose, pose.action == .scroll || pose.action == .dizzy {
            let r = FloorRoll(pose)
            roll = r
            let a = sin(r.angle), b = cos(r.angle)
            let x = sin(r.axis), z = -cos(r.axis)
            // Rotate the eye vector into local coordinates with the inverse
            // axis-angle transform. Split it into heading, elevation and bank
            // so the same projection drives silhouettes, faces and depth order.
            let ex = 0.954*x*z*(1-b)+0.30*z*a
            let ez = 0.954*(b+z*z*(1-b))-0.30*x*a
            elevation = 0.30*b+0.954*x*a
            horizontal = hypot(ex,ez)
            bank = atan2(-z*a,0.954*b-0.30*x*a)
            let q = angle-atan2(ex,ez)
            s = sin(q); c = cos(q)
            floorAxis = V(a*(z*cos(angle)+x*sin(angle)),b,a*(z*sin(angle)-x*cos(angle)))
        } else {
            roll = nil
            elevation = 0.30; horizontal = 0.954; bank = 0
            s = sin(angle); c = cos(angle)
            floorAxis = V(0,1,0)
        }
        shapes.reserveCapacity(90)
        surface.reserveCapacity(32)
    }
    // Use the lowest supporting paw, hip, shoulder or cheek as the floor
    // contact. A narrow smooth minimum softens the handoff between joints.
    func support(_ v:V,_ r:Double) {
        guard roll != nil else { return }
        let h = v.x*floorAxis.x+v.y*floorAxis.y+v.z*floorAxis.z-r
        let overlap = max(0,1-abs(h-bottom)/3.2)
        bottom = min(h,bottom)-0.8*overlap*overlap
    }
    func onFloor(_ pivot:Double,hover:Bool = false,_ draw:()->Void) {
        guard let roll else { draw(); return }
        let y = 31-horizontal*pivot
        let contact = bottom.isFinite ? bottom-pivot*floorAxis.y : -pivot
        let weight = min(1,roll.tuck*4)
        let low = hover ? -pivot : -pivot+(contact+pivot)*weight
        let down = 31+0.954*low*(1-roll.squash)+0.24*roll.drift
        p.group(roll.drift,down,0,1+0.4*roll.squash,1-roll.squash) {
            p.group(0,0,bank) { p.group(0,-y) { draw() } }
        }
    }
    private var lean = 0.0, squeeze = 0.0, wind = 0.0, pressure = 0.0, impact = 0.0
    func soften(_ travel:Travel) {
        // Gradual bend from the floor up. Every joint, face detail and ear
        // samples this field, so the body settles as one continuous shape.
        wind = travel.anticipation
        pressure = travel.press
        impact = travel.impact
        lean = 4.3*travel.lean + 0.05*travel.leanVelocity
        squeeze = 0.039*pressure + 0.017*impact - 0.014*wind + 0.022*travel.settling
    }
    private func shear(_ height:Double)->Double {
        let h = max(0,height/50)
        return lean*h*h/(h+0.40)
    }
    func project(_ w:V) -> V {
        let z = w.z*c-w.x*s
        let height = horizontal*w.y-elevation*z
        return V(w.x*c+w.z*s+shear(height),31-height*(1-squeeze),z*horizontal+w.y*elevation)
    }
    // Inverse camera basis for details constructed across a projected limb.
    func screenVector(_ x:Double,_ y:Double) -> V {
        V(c*x-s*elevation*y, -horizontal*y, s*x+c*elevation*y)
    }
    // Undo the soft deformation at both endpoints before solving in 3D.
    func reach(_ end:V,_ target:Reach,_ radius:Double) -> V {
        let here = project(end)
        let dx = target.x-here.x, dy = target.y-here.y
        let back = radius*(0.36-0.27*pressure)/max(1,hypot(dx,dy))
        let weight = target.amount*(1-min(1,back))
        // The centre of the pad travels about one point through contact.
        // Keep the actual target inside its outline even on the smallest paw.
        // With the paw seen end-on, a slightly higher backswing and a soft
        // forward stretch make the tap readable without shifting the body.
        let axial = smooth((abs(c)-0.70)/0.30)
        let strike = radius*((0.26+0.16*axial)*impact-(0.34+0.14*axial)*wind)
        let y = (dy*weight+strike*target.amount)/(1-squeeze)
        let h = (31-here.y)/(1-squeeze)
        let x = dx*weight + shear(h)-shear(h-y)
        return end + screenVector(x,y)
    }
    func grip(_ point:V,_ carry:Carry)->V {
        let pos = carry.grip
        return reach(point,Reach(x:pos.0,y:pos.1,amount:carry.lift),0)
    }
    func contactPad(_ point:V,_ target:Reach,_ radius:Double,_ flatten:Double,_ ink:String) {
        crown(point,radius*(0.9+0.12*target.amount+0.33*flatten),
                    radius*(0.9+0.1*target.amount-0.19*flatten),ink)
    }
    func add(_ v:V,_ r:V,_ ink:String) {
        let rx = hypot(c*r.x,s*r.z)
        let ry = hypot(horizontal*r.y,elevation*hypot(s*r.x,c*r.z))
        shapes.append(Shape(pos:project(v),radii:V(rx,ry,0),color:ink,end:nil,tip:0))
    }
    func span(_ from:V,_ to:V,_ r:Double,_ t:Double,_ ink:String,maxDepth:Double = .infinity) {
        var a = project(from), b = project(to)
        a.z = min(maxDepth,a.z)
        b.z = min(maxDepth,b.z)
        shapes.append(Shape(pos:a,radii:V(repeating:r),color:ink,end:b,tip:t))
    }
    func polygon(_ verts:[V], _ ink:String, depth:Double? = nil) {
        let view = verts.map(project)
        var center = view.reduce(V.zero,+)/Double(view.count)
        if let depth { center.z = depth }
        shapes.append(Shape(pos:center,radii:.zero,color:ink,end:nil,tip:0,points:view.map { ($0.x,$0.y) }))
    }
    func render(layerAt depth:Double = .infinity, _ layer:()->Void = {}) {
        // A pale coat needs one outer edge even on white windows. Trace the
        // combined contour before painting the ears, tail or face details.
        if let contour, let fur = surface.first?.color {
            let coat = surface + shapes.filter { $0.color == fur && $0.points == nil }
            Silhouette.draw(p,coat,fur,outline:contour)
        }
        var hasSkin = false
        let plane = surface.first.map { ($0.pos.z+($0.end ?? $0.pos).z)*0.5 } ?? 0
        func paintSkin() {
            if !hasSkin, let body = surface.first {
                Silhouette.draw(p,surface,body.color)
                hasSkin = true
            }
        }
        var painted = false
        shapes.sort { ($0.pos.z+($0.end ?? $0.pos).z) < ($1.pos.z+($1.end ?? $1.pos).z) }
        for q in shapes {
            if q.pos.z+(q.end ?? q.pos).z >= 2*plane { paintSkin() }
            if !painted && q.pos.z+(q.end ?? q.pos).z >= 2*max(depth,plane) {
                layer()
                painted = true
            }
            if let pts = q.points { p.poly(pts,q.color); continue }
            let v = q.pos, r = q.radii.x
            guard let b = q.end else {
                p.oval(v.x,v.y,r,q.radii.y,q.color)
                continue
            }
            let d = hypot(b.x-v.x,b.y-v.y), t = q.tip
            let c = p.c
            c.setFillColor(p.color(q.color))
            if d > abs(r-t)+0.001 {
                let a = atan2(b.y-v.y,b.x-v.x)
                let h = acos((r-t)/d)
                c.addArc(center:CGPoint(x:v.x,y:v.y),radius:r,startAngle:a+h,endAngle:a-h,clockwise:false)
                c.addArc(center:CGPoint(x:b.x,y:b.y),radius:t,startAngle:a-h,endAngle:a+h,clockwise:false)
                c.closePath()
                c.fillPath()
            } else {
                let center = r>t ? v:b
                p.dot(center.x,center.y,max(r,t),q.color)
            }
        }
        paintSkin()
        if !painted { layer() }
    }
}

struct SoftPart {
    let a:Pose
    let scene:Scene
    let center:V
    let size:V
    let yaw,pitch,roll:Double
    var sway:Double { sin(3.7*a.time+0.4) }
    var flick:Double {
        let t = (a.time+0.26).truncatingRemainder(dividingBy:3.72)
        return t<0.32 ? pow(sin(t*9.817),2):0
    }
    func world(_ local:V)->V {
        var w = local*size
        // Fold long ears back progressively from their roots.
        if scene.tuck>0 && local.y>10 {
            let fold = scene.tuck*max(0,local.y-14)
            w.y -= fold*0.58
            w.z -= fold*0.48
        }
        let x = w.x*cos(roll)-w.y*sin(roll), y = w.y*cos(roll)+w.x*sin(roll)
        let z = w.z*cos(pitch)-y*sin(pitch)
        return center+V(x*cos(yaw)+z*sin(yaw),y*cos(pitch)+w.z*sin(pitch),z*cos(yaw)-x*sin(yaw))
    }
    func ball(_ x:Double,_ y:Double,_ z:Double,_ radius:Double,_ color:String) {
        oval(x,y,z,radius,radius,radius,color)
    }
    func oval(_ x:Double,_ y:Double,_ z:Double,_ rx:Double,_ ry:Double,_ rz:Double,_ color:String) {
        scene.add(world(V(x,y,z)),size*V(rx,ry,rz),color)
    }
    func taper(_ start:(Double,Double,Double),_ end:(Double,Double,Double),_ base:Double,_ tip:Double,_ color:String) {
        scene.span(world(vector(start)),world(vector(end)),base*size.x,tip*size.x,color)
    }
}

struct SoftRig {
    var profile = false
    var gait = Gait.gallop
    var contour:String?
    var fur = "18171B", under = "08070B", eye = "FFCB49", accent = "FFC049"
    var neck = 0.0, head = 18.0, headY = 0.96, rump = 13.0, chest = 12.0, back = 15.0
    var leg = 22.0, paw = 4.4, stride = 1.0, bounce = 1.0
    var tail = 36.0, plume = 3.4, tip = "", curl = 1.1, rings = 0
    var portrait:((Pen,SoftPart)->Void)?
    var headArt:(SoftPart)->Void = {_ in}
    var bodyArt:(SoftPart)->Void = {_ in}
    var power:(Pen,Pose)->Void = {_,_ in}
    func draw(_ p:Pen,_ a:Pose) {
        let k = a.action, u = a.u, wave = a.phase
        let travel = a.travel ?? .preview(a)
        let g = Gesture(a,travel)
        let phase = travel.cycle*2*Double.pi
        let active = travel.weight, fast = active*travel.fast
        let bound = fast*gait.suspension
        let extend = cos(phase-2.4)
        let gather = (1-extend)*0.5
        let rest = travel.sit, doze = travel.asleep
        let shake = k == .gentle ? a.pulse:g.fall
        let press = travel.press
        let direction = atan2(a.dx,a.dy)*(1-rest) + g.spin + 0.15*g.sway
        let scene = Scene(p,direction,a)
        let yaw = atan2(scene.s,scene.c)
        let tuck = scene.tuck
        // A small windup and a brief landing compression frame each jump.
        let special = k == .special
        let hop = special ? pow(sin(.pi*cap((u-0.12)/0.68)),2):0
        let brace = special ? (u<0.12 ? pow(sin(.pi*u/0.12),2) : pow(sin(.pi*cap((u-0.80)/0.2)),2)):0
        let jump = 9*g.skip+2.4*g.nod + 12*hop + 6*g.release + (k == .wake ? 5*a.pulse:0)
        let breath = sin(a.time*(2.55-0.75*doze))
        let settling = 2.6*g.brace+2.7*travel.settling + 2.8*brace
        let pad = (active-fast)*1.05 + fast*(1-min(1,gait.suspension))*1.8
        let trot = pad*bounce*sin(phase*2-0.5)
        let pelvisLift = bounce*bound*(1.2-2.9*cos(phase-0.66)+2.25*extend)
        let shoulderLift = bounce*bound*(1.0-2.75*cos(phase-3.98)+2.35*extend)
        let clearance = profile ? max(0,rump+6.5-leg)*(0.50+0.50*active) + 1.75*fast : 0
        let low = k == .scroll ? g.rest : 0
        let stance = (leg+2*g.stretch-2*g.hold-2*g.pull+clearance+trot+pelvisLift+jump+0.45*breath-settling)*(1-rest)+(rump+0.3*breath)*rest
        let hipH = stance+(rump+0.4-stance)*low
        let shoulder = leg+clearance+1+shoulderLift-trot*0.67+jump+0.72*breath+rest*2-press*2-settling
        let dip = travel.impact*1.1+7*g.stretch+4*g.hold+2*g.pull+3*g.fall+2.5*scene.tuck
        let breastH = (shoulder-dip)*(1-g.rest)+(chest+breath*0.5)*g.rest
        let length = back*(1-0.53*rest-0.25*tuck+low*(0.18+0.18*tuck))*(1+0.09*hop+bound*(0.13*extend-0.045))
        let wiggle = 2.3*g.sway + (active-0.65*fast)*1.45*sin(phase)
        let bank = travel.bank
        let hip = V(-wiggle-bank*1.5,hipH,-length-3*g.pull)
        let collar = V(wiggle+bank*1.8,breastH,length+2*g.stretch+3*g.pull+2*g.hold)
        scene.soften(travel)
        scene.contour = contour
        let spine = collar-hip
        let spineAngle = atan2(spine.y,spine.z)
        let mid = hip+spine*0.5+V(0,4.3*bound*gather,0)
        let body = SoftPart(a:a,scene:scene,center:mid,size:V(1,1,magnitude(spine)/(2*back)),yaw:0,pitch:spineAngle,roll:0)
        if a.bones { scene.links = [(hip,mid),(mid,collar)] }
        scene.skin(hip,mid,rump,0.89*(rump+chest)/2,fur)
        scene.skin(mid,collar,0.89*(rump+chest)/2,chest,fur)
        bodyArt(body)
        let headH = breastH-3.6*scene.tuck+low*(2.4+2*tuck)+(head*0.83+2+neck)*(1-g.rest)+g.rest*(head*headY-chest+1)
        // The neck absorbs the shoulder's impact. The nose leads on turns.
        let headBob = 0.56*trot-0.4*shoulderLift+bound*sin(phase-2.7)
        let lean = fast*(4.2+1.2*extend) + 2.6*travel.settling+1.7*g.pull
        let headCenter = V(2.7*g.sway+wiggle+doze*7+bank*5+2.5*scene.tuck*sin(a.phase),headH+headBob+press*0.8-lean,collar.z+5.5-3.0*scene.tuck+low*(3+3*tuck)+g.rest*2+lean*1.48+travel.extensionPhase)
        scene.support(hip,rump)
        scene.support(collar,chest)
        scene.support(headCenter,head*0.95)
        if a.bones { scene.links.append((collar,headCenter)) }
        scene.skin(collar,headCenter,chest*0.86,head*0.68,fur)
        let look = a.gaze.x+0.32*g.listen+0.18*g.sway+0.045*active*sin(phase)+0.09*(1-active)*sin(a.time*1.45)+doze*0.74
            + 0.20*travel.turnLag+0.055*(travel.taps.y-travel.taps.x)
        let pitch = a.gaze.y+0.06+low*(0.37+0.08*tuck)-0.20*scene.tuck+g.look+0.045*breath+bound*0.097*sin(phase-1.2)-fast*0.04+0.12*hop+0.08*g.nod-doze*0.19
        let tilt = 0.10*g.listen-0.25*g.sway+0.14*g.fall+0.041*sin(2.4*a.time)-0.3*doze-travel.lean*0.14+0.045*press*sin(yaw)
        let headPart = SoftPart(a:a,scene:scene,center:headCenter,size:V(head/18,head*headY/17,head/18),yaw:look,pitch:pitch,roll:tilt)
        scene.crown(headCenter,head*0.86,head*headY*0.92,fur)
        if portrait == nil { headPart.oval(0,0,0,18,17,16,fur) }
        headArt(headPart)
        let blink = max(0,1-abs(a.time.truncatingRemainder(dividingBy:3.75)-2.4)*11)
        for side in [-1.0,1.0] where !profile {
            // Foreshorten the whole eye together, including the glint, before
            // it crosses the edge of the face in a three-quarter view.
            let facing = 0.88*cos(yaw+look)-side*0.49*sin(yaw+look)
            let visibility = smooth((facing-0.16)/0.33)
            let closed = max(max(blink,doze),shake,scene.tuck)
            if visibility>0.03 && !eye.isEmpty {
                let w = 3.55*visibility
                let height = (4.85-4.05*closed)*sqrt(visibility)
                let z = 13.4+0.8*visibility
                headPart.oval(side*8.35,0.2,z,w,height,2.0*visibility,eye)
                if height>1.25 && eye != "18171B" {
                    headPart.oval(side*8.35,0.25,z+0.75*visibility,w*0.49,height*0.69,1.04*visibility,"16121A")
                }
                if height>3 { headPart.ball(side*8.35-0.6*visibility,2.1,z+1.15*visibility,0.83*visibility,"FFFDF2") }
            }
        }
        if eye != "" && k == .volume && cos(yaw+look)>0.25 {
            headPart.oval(0,-7,16.2,2.6,3.6*a.pulse+0.2,1.2,"FD8F85")
        }
        drawTail(scene,a,hip,k == .dizzy ? min(1,rest+tuck):rest,doze)
        var carried = a.carry
        carried?.orient(scene.s,scene.c,depth:back+4.5,height:17.8)
        for front in [false,true] {
            for side in [-1.0,1.0] {
                let base = front ? collar:hip
                let radius = front ? chest:rump
                let root = base+V(side*radius*0.57,0,0)
                let step = gait.foot(travel,front,side)
                let stepZ = travel.groundCycle>0 ? step.z : step.z*stride*(profile ? 1.03+0.11*fast:1)
                let raise = step.y*min(1,leg/20)*(profile ? 0.88:1)
                let grip = front ? travel.grip:0
                var foot = V(side*radius*0.59+step.lateral,paw+raise+jump,base.z+stepZ)
                // Keep the stance sweep independent of spinal extension.
                foot.z += (front ? 1.0:-1.0)*(back-length)*active*(1-rest)
                if profile {
                    // Stagger the resting paws when viewed in profile. The
                    // offsets vanish before stance so ground travel stays linear.
                    foot.z += side*scene.s*(front ? 2.3:-2.3)*(1-active)*(1-doze)
                    foot.z += (front ? 1.0:-1.0)*fast*1.3
                }
                foot.y += hop*(front ? 13:2)
                foot.z += (front ? 10:-2)*g.stretch
                if front {
                    foot.z += 9*g.hold+3*g.release
                    foot.x += side*(3*g.hold+4*g.stretch)
                    foot.y += (side<0 ? 9:2)*g.hold+4*g.release
                }
                foot.z += hop*(front ? 8:-6)+(!front ? rest*9:0)
                if grip>0 {
                    foot.y += (leg*0.65+2*cos(phase)-foot.y)*grip
                    foot.z += (base.z+13+6*g.pull-foot.z)*grip
                }
                if tuck>0 { foot += (V(side*6,leg*0.59,base.z*0.65)-foot)*tuck }
                if g.rest>0 { foot += (V(side*6,paw,base.z+8)-foot)*g.rest }
                foot += V(side*3,front ? 3:0,front ? 4:-3)*g.skip
                foot += V(side*2*g.fall,4*side*g.kick,5*g.kick*(front ? -1:1))
                if front && g.wave>0 && side != (a.reach?.side ?? 1) {
                    // Lead with the elbow on a right click. On a middle click the
                    // free paw stretches out beside the cheek, clear of the tail.
                    let lifted = k == .both
                    let raised = root + V(side*(lifted ? 26:25),lifted ? 11:0,4)
                    foot += (raised-foot)*g.wave
                }
                if front, let target = a.typing?.pad(side) ?? a.reach, target.side == side {
                    foot = scene.reach(foot,target,paw)
                    scene.contactPad(foot,target,paw,travel.padPressure,fur)
                } else if front, let page = carried, side == -page.side {
                    foot = scene.grip(foot,page)
                    let actual = scene.project(foot)
                    carried?.attach(actual.x,actual.y)
                }
                if scene.tuck>0 {
                    let stagger = side*sin(a.phase)*1.7
                    foot += V(side*2.0,(front ? -4.8:-5.6)+stagger,front ? 9:-2)*scene.tuck
                }
                scene.support(foot,paw)
                legChain(scene,root,foot,front,fur,step.toe)
            }
        }
        scene.onFloor((leg+head*0.35)*(1-low)+low*(head-1)) {
            p.group {
                if profile {
                    scene.render(layerAt:scene.project(headCenter).z+19) {
                        portrait?(p,headPart)
                        FaceTurn(headPart).eyes(p,eye,max(blink,doze,shake))
                    }
                } else { scene.render() }
                carried?.draw(p,coat:fur,edge:contour)
                if a.bones { scene.skeleton() }
            }
        }
        if !a.effects { return }
        if k == .special { power(p,a) }
        if k == .loading || k == .gentle || k == .dizzy {
            for i in 0..<6 {
                let q = wave+Double(i)*Double.pi/3
                let x = 29*cos(q), y = -43+10*sin(q)
                if k == .loading { p.dot(x,y,1+Double(i)*0.53,accent) }
                else { p.star(x,y,a.pulse*(k == .dizzy ? 6:4),accent) }
            }
        }
        if k == .sleep {
            let y = -11+5*sin(a.time*2)
            p.line([(23,y),(30,y),(23,y+7),(30,y+7)],fur,2.4)
        }
    }
    private func legChain(_ scene:Scene,_ root:V,_ end:V,_ front:Bool,_ ink:String,_ toe:Double) {
        // Two-link inverse kinematics in the longitudinal plane. Bend away from
        // the opposing leg and preserve contact even as the spine changes height.
        let delta = end-root
        let d = max(0.01,magnitude(delta))
        let segment = max(d/2,(leg-paw)*0.555)
        let normal = V(0,-delta.z,delta.y)/max(0.01,hypot(delta.z,delta.y))
        let bend = min(leg*0.39,sqrt(max(0,segment*segment-d*d*0.25)))
        let elbow = root+delta*0.5+normal*(front ? bend:-bend)
        if !scene.links.isEmpty { scene.links += [(root,elbow),(elbow,end)] }
        scene.skin(root,elbow,paw*(front ? 1.35:1.65),paw*0.93,ink)
        scene.skin(elbow,end,paw*0.93,paw*0.81,ink)
        let toes = end+V(0,-0.48-1.4*toe,paw*(0.47-0.38*toe))
        scene.skin(end,toes,paw*0.84,paw*0.9,ink)
        if !scene.links.isEmpty { scene.links.append((end,toes)) }
    }
    private func drawTail(_ scene:Scene,_ a:Pose,_ hip:V,_ rest:Double,_ doze:Double) {
        if tail<0.1 { return }
        let travel = a.travel ?? .preview(a)
        let fast = travel.fast*travel.weight
        let salute = Gesture(a,travel).wave
        let count = 18
        var pos = hip+V(0,rump*0.24,-rump*0.5), prev = plume*0.73
        for i in 1...count {
            let f = Double(i)/Double(count)
            let wag = sin(a.time*3.7-2.4*f)*0.23 - tanh(scene.s*3.2+0.45)*abs(scene.c)*0.75*min(tail/36,1)
            let trail = sin(travel.cycle*2*Double.pi-2.6*f-0.9)
            let held = curl*(0.62+0.82*f)+0.17*sin(a.time*2.45-2*f)
            let arc = held*(1-0.72*fast-0.74*salute)+fast*(0.15+0.22*trail)+0.19*travel.settling
            let swish = a.action == .gentle ? 0.42*a.pulse*sin(2.5*a.phase-2.2*f):0
            let turn = wag*(1-fast*0.68)-travel.bank*f*0.57+swish+salute*0.73
            var dir = V(sin(turn),sin(arc)*cos(turn),-cos(arc)*cos(turn))
            let sweep = 0.6+f*2.65
            let sleeping = V(sin(sweep),-0.38-0.14*doze,-cos(sweep))
            dir = dir*(1-rest)+sleeping*rest
            if scene.tuck>0 {
                let folded = V(-sin(0.3+f*2.3),0.4-0.8*f,-cos(0.3+f*2.3))
                dir += (folded-dir)*scene.tuck
            }
            var next = pos+dir*(tail/Double(count))
            let r = plume*(0.69+0.41*sin(Double.pi*f)-0.18*f)
            next.y = max(r,next.y)
            let band = rings>0 ? Int(f*Double(rings*2)-0.001)%2 == 1 : f>0.74
            if a.bones && i%3 == 0 { scene.links.append((i == 3 ? hip:scene.links.last!.1,next)) }
            scene.span(pos,next,prev,r,band && !tip.isEmpty ? tip:fur)
            pos = next; prev = r
        }
    }
}

extension SoftPart {
    func linked(_ start:(Double,Double,Double),_ end:(Double,Double,Double),_ base:Double,_ tip:Double,_ color:String) {
        taper(start,end,base,tip,color)
        if a.bones { scene.links.append((world(vector(start)),world(vector(end)))) }
    }
}

// Face marks travel together in the head's local screen plane. Their paths
// follow the cheeks and exit through the contour instead of shrinking to dots.
struct FaceTurn {
    let part:SoftPart
    let sign,angle,tilt:Double
    init(_ part:SoftPart) {
        self.part = part
        let q = atan2(part.scene.s,part.scene.c)+part.yaw
        sign = sin(q)<0 ? -1:1
        angle = acos(max(-1,min(1,cos(q))))*180 / .pi
        tilt = -part.roll*cos(q)-sin(q)*(part.pitch-0.08)
    }
    func ease(_ a:Double,_ b:Double)->Double { smooth((angle-a)/(b-a)) }
    var profile:Double { abs(sin(angle * .pi/180)) }
    var midline:Double { 17*angle/90 }
    var baseline:Double { part.scene.faceDrop+2.6+0.8*cos(angle * .pi/180)-11*(part.pitch-0.07) }
    func x(_ side:Double,_ spacing:Double = 8.35)->Double {
        if side>0 { return spacing+6.35*profile+13*ease(49,66) }
        let t = min(1,angle/90)
        return -spacing + (spacing+8.5)*t*(0.68+0.32*t)+19*ease(89,136)
    }
    func width(_ side:Double)->Double {
        side>0 ? 1-0.33*ease(10,53) : 1-0.17*ease(77,116)
    }
    func clipped(_ p:Pen, _ art:()->Void) {
        guard angle<134 else {return}
        let q = part.scene.project(part.center)
        // Match the foreshortening of the ellipsoid drawn by Scene.add.
        let halfWidth = hypot(18*part.scene.c,16*part.scene.s)
        let halfHeight = 16.55
        p.group(q.x,q.y,tilt,sign*part.size.x,part.size.y) {
            p.c.addEllipse(in:CGRect(x:-halfWidth,y:-halfHeight,width:2*halfWidth,height:2*halfHeight))
            p.c.clip()
            art()
        }
    }
    func eyes(_ p:Pen, _ ink:String, _ closed:Double) {
        guard !ink.isEmpty else {return}
        clipped(p) {
            for side in [-1.0,1] {
                let cx = x(side), y = baseline, w = width(side)
                let h = 4.6-3.95*closed
                p.oval(cx,y,3.25*w,h,ink)
                if ink != "18171B" && h>1.2 { p.oval(cx,y,1.72*w,h*0.76,"1F1520") }
                if h>2.2 { p.dot(cx-0.62*sign*w,y-1.7,0.88*w*(1-closed),"FFFCEE") }
            }
        }
    }
}

// The rig supplies a centerline and widths. Blend the signed distances before
// finding the outer contour so a shoulder, elbow or knee has no internal edge.
// Only the local bounding box of each bone contributes to the field.
private struct Silhouette {
    typealias Point = SIMD2<Double>
    static func draw(_ pen:Pen,_ spans:[Scene.Shape],_ color:String,outline:String? = nil) {
        guard !spans.isEmpty else { return }
        let n = 96, step = 1.75, half = n/2
        var field = [Double](repeating:50,count:n*n)
        var left = n, right = 0, top = n, bottom = 0
        for q in spans {
            let a = q.pos, b = q.end ?? q.pos
            let r = q.radii.x, s = q.end == nil ? r:q.tip
            let dx = b.x-a.x, dy = b.y-a.y
            let ll = dx*dx+dy*dy, dr = s-r
            let blend = min(5.6,0.68*min(r,s))
            let margin = max(r,s)+blend+step
            let l = max(1,Int(floor((min(a.x,b.x)-margin)/step))+half)
            let u = min(n-2,Int(ceil((max(a.x,b.x)+margin)/step))+half)
            let t = max(1,Int(floor((min(a.y,b.y)-margin)/step))+half)
            let v = min(n-2,Int(ceil((max(a.y,b.y)+margin)/step))+half)
            guard l<=u && t<=v else { continue }
            left = min(l,left); right = max(u,right); top = min(t,top); bottom = max(v,bottom)
            let inv = 1/max(0.00001,ll)
            let slope = dr/sqrt(max(0.00001,ll-dr*dr))
            let ys = q.end == nil ? r/q.radii.y:1
            for j in t...v {
                let y = (Double(j-half)*step-a.y)*ys
                for i in l...u {
                    let x = Double(i-half)*step-a.x
                    let f = ll<=dr*dr ? (dr>0 ? 1.0:0.0) : cap((x*dx+y*dy+abs(x*dy-y*dx)*slope)*inv)
                    let vx = x-dx*f, vy = y-dy*f
                    let distance = sqrt(vx*vx+vy*vy)-(r+dr*f)
                    let idx = j*n+i
                    let old = field[idx]
                    let join = max(0,blend-abs(old-distance))
                    field[idx] = min(old,distance)-0.25*join*join/blend
                }
            }
        }
        guard left<right && top<bottom else { return }
        // Each grid edge has one shared index. Trace each loop once, including
        // negative space between the tucked paws and the chest.
        // An edge ID fits in 15 bits even at the far corner of the grid.
        // Store links only inside the active bounds plus one sample of
        // padding on each side. Coordinates still use the full field grid.
        let stride = right-left+3
        let origin = (top-1)*n+left-1
        var next = [Int16](repeating:-1,count:2*stride*(bottom-top+3))
        var first = [Int](); first.reserveCapacity(240)
        func link(_ from:Int,_ to:Int) { next[from] = Int16(to); first.append(from) }
        for y in top-1...bottom {
            var b = field[y*n+left-1]<0, c = field[(y+1)*n+left-1]<0
            for x in left-1...right {
                let k = y*n+x
                let a = b, d = c
                b = field[k+1]<0
                c = field[k+n+1]<0
                if a==b && b==c && c==d { continue }
                let north = 2*((y-top+1)*stride+x-left+1)
                let west = north+1, east = west+2, south = north+2*stride
                switch (a ? 1:0)+(b ? 2:0)+(c ? 4:0)+(d ? 8:0) {
                case 1: link(north,west)
                case 2: link(east,north)
                case 3: link(east,west)
                case 4: link(south,east)
                case 5: link(north,west); link(south,east)
                case 6: link(south,north)
                case 7: link(south,west)
                case 8: link(west,south)
                case 9: link(north,south)
                case 10: link(west,south); link(east,north)
                case 11: link(east,south)
                case 12: link(west,east)
                case 13: link(north,east)
                case 14: link(west,north)
                default: break
                }
            }
        }
        func point(_ edge:Int)->Point {
            let local = edge/2, horizontal = edge%2==0
            let k = origin+(local/stride)*n+local%stride
            let h = field[k]/(field[k]-field[k+(horizontal ? 1:n)])
            return Point(Double(k%n-half)+(horizontal ? h:0),Double(k/n-half)+(horizontal ? 0:h))*step
        }
        let ctx = pen.c
        ctx.beginPath()
        for edge in first where next[edge]>=0 {
            var cur = Int(next[edge])
            var last = point(cur)
            var mid = (point(edge)+last)*0.5
            ctx.move(to:.init(x:mid.x,y:mid.y))
            while cur>=0 && next[cur]>=0 {
                let ix = Int(next[cur])
                next[cur] = -1
                let following = point(ix)
                mid = (last+following)*0.5
                ctx.addQuadCurve(to:.init(x:mid.x,y:mid.y),control:.init(x:last.x,y:last.y))
                last = following
                cur = ix
            }
            ctx.closePath()
        }
        ctx.setFillColor(pen.color(color))
        if let outline {
            ctx.saveGState()
            ctx.setLineWidth(2.55)
            ctx.setStrokeColor(pen.color(outline))
            ctx.drawPath(using:.eoFillStroke)
            ctx.restoreGState()
        } else { ctx.drawPath(using:.eoFill) }
    }
}
