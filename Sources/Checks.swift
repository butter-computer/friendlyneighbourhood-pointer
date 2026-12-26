import AppKit
func checkReactions() {
    let m = Motion()
    let origin = CGPoint.zero
    _ = m.frame(0,origin,held:false)
    m.systemEvent(0.2,busy:true,volume:false)
    let busy = m.frame(0.22,origin,held:false)
    precondition(busy.action == .loading)
    for i in 1...100 {
        let now = 0.22+Double(i)/60
        m.systemEvent(now,busy:true,volume:false)
        let loop = m.frame(now,origin,held:false)
        precondition(loop.action == .loading && loop.t>busy.t)
    }
    precondition(m.frame(2.1,origin,held:false).action == .idle)
    m.systemEvent(2.2,busy:false,volume:true)
    precondition(m.frame(2.27,origin,held:false).action == .volume)
    m.down(0,origin,2.28)
    let point = CGPoint(x:40,y:0)
    for i in 0...45 {
        let now = 2.29+Double(i)/60
        m.systemEvent(now,busy:true,volume:true)
        let drag = m.frame(now,point,held:true,item:i>30 ? .file:nil)
        precondition(drag.action == .drag)
        if i<8 { precondition(drag.carry == nil) }
        if i>=19 { precondition(drag.carry?.kind == (i>30 ? .file:.toy)) }
    }
    _ = m.frame(3.06,point,held:false)
    let drop = m.frame(3.21,point,held:false)
    precondition(drop.action == .release && drop.gaze.y<0)
    precondition(m.frame(3.65,point,held:false).carry == nil)
    for fps in [30,60,120] {
        for force in [32.0,145.0] {
            let state = Motion()
            let action:Action = force>100 ? .dizzy:.gentle
            var seen = false
            for i in 0...3*fps {
                let t = Double(i)/Double(fps)
                let x = t<0.50 ? force*sin(8*Double.pi*t):0
                let f = state.frame(t,CGPoint(x:x,y:0),held:false)
                if f.action == action { seen = true }
                if i == 3*fps { precondition(seen && f.action == .idle && f.love == nil) }
            }
        }
    }
    let end = Topple(1)
    precondition(Topple(0).turn == 0 && abs(end.turn-4*Double.pi)<0.00001)
    precondition(Topple(0.7).fall>0.9 && end.fall == 0 && end.stars == 0)
    let taps = Motion()
    taps.down(0,origin,1)
    taps.down(0,origin,1.2)
    precondition(taps.frame(1.35,origin,held:false).gaze.y>0.15)
    let wake = Pose.sample(.wake,0.6)
    precondition(Gesture(wake,Travel.preview(wake)).wave>0.65)
    let pat = Motion()
    _ = pat.frame(0,origin,held:false)
    pat.down(0,origin,0.1)
    for i in 0...72 { _ = pat.frame(0.1+Double(i)/60,origin,held:true) }
    precondition(pat.frame(1.32,origin,held:false).love != nil)
    print("Reaction timing, shake strength, recovery, busy and volume priority, toy and file pickup passed")
}
func checkMotion() {
    let m = Motion(), origin = CGPoint.zero
    func expect(_ t:Double,_ a:Action,_ x:Double = 0,_ held:Bool = false) {
        let f = m.frame(t,CGPoint(x:x,y:0),held:held)
        precondition(f.action == a,"At \(t) expected \(a) got \(f.action)")
    }
    expect(0,.idle); expect(5,.sit); expect(6.7,.stretch); expect(8.4,.sit); expect(10,.lieDown); expect(16,.sleep); expect(16.01,.wake,2)
    expect(17,.walk,4); expect(17.02,.run,55)
    m.down(0,origin,18); expect(18.01,.left,0,true); expect(18.03,.drag,20,true)
    expect(18.05,.release,20); expect(18.6,.idle,20)
    m.down(1,origin,19); expect(19.1,.right); m.down(2,origin,20); expect(20.1,.both)
    for (j,a) in [Action.special,.loading,.volume,.scroll].enumerated() {
        let t = 21.0 + Double(j)*3
        m.trigger(a,t); expect(t+0.1,a); expect(t+2,.idle)
    }
    for d in [36.0,136.0] {
        let w = Motion()
        for i in 0...4 { _ = w.frame(Double(i)*0.08,CGPoint(x:i%2 == 0 ? 0:d,y:0),held:false) }
        precondition(w.action == (d<100 ? .gentle : .dizzy))
    }
    m.down(0,origin,34)
    expect(34.36,.hold,0,true)
    expect(34.45,.drag,20,true)
    expect(34.53,.drag,0,true)
    expect(34.6,.release)
    for i in 1...90 {
        let pose = m.frame(34.6+Double(i)/60,origin,held:false)
        precondition(pose.travel!.tension.isFinite)
        if i == 90 { precondition(abs(pose.travel!.tension)<0.001 && pose.action == .idle) }
    }
    let transfer = Motion()
    _ = transfer.frame(0,origin,held:false)
    transfer.down(0,origin,0.1)
    let paw = transfer.frame(0.3,origin,held:true).travel!.paw(-1)
    let mid = transfer.frame(0.316,CGPoint(x:8,y:0),held:true)
    precondition(mid.action == .drag && mid.travel!.paw(-1)>0.75*paw && mid.travel!.paw(1)==0)
    // A one-point oscillation must not turn the head or bank the torso.
    for fps in [30.0,60,120] {
        let slow = Motion()
        var tracking = PointerTracking()
        var lastX = 0.0
        for frame in 0...60 {
            let t = Double(frame)/fps
            let point = CGPoint(x:frame%2 == 0 ? 0:1,y:0)
            let pose = slow.frame(t,point,held:false)
            let shown = tracking.update(point,t)
            precondition(abs(atan2(pose.dx,pose.dy)-0.48)<0.01 && abs(pose.travel!.bank)<0.01)
            precondition(abs(shown.x-lastX)<0.9 && tracking.movement<0.001)
            lastX = shown.x
        }
        // A single four-point correction used to trigger a full turn
        // and displace the pal's center by over twenty points.
        for sign in [-1.0,1.0] {
            let nudge = Motion()
            let first = nudge.frame(0,origin,held:false)
            for i in 1...Int(fps/2) {
                let a = nudge.frame(Double(i)/fps,CGPoint(x:4*sign,y:0),held:false)
                precondition(hypot(first.dx-a.dx,first.dy-a.dy)<0.17)
                precondition(a.travel!.weight<0.32 && a.action != .run)
            }
        }
        // Intentional slow travel still turns the cat. A fast stroke has no lag.
        var prior = 0.48
        for frame in 1...Int(fps) {
            let t = (60+Double(frame))/fps
            let pt = CGPoint(x:-Double(frame)*60/fps,y:0)
            let pose = slow.frame(t,pt,held:false)
            let heading = atan2(pose.dx,pose.dy)
            precondition(abs(heading-prior)<=6.01/fps)
            prior = heading
            let shown = tracking.update(pt,t)
            precondition(abs(shown.x-pt.x)<1.26)
        }
        precondition(prior < -1.5)
        let fastPoint = CGPoint(x:200,y:20)
        precondition(tracking.update(fastPoint,1+61/fps) == fastPoint)
    }
    for kind in [DragKind.file,.text] {
        let drag = Motion()
        _ = drag.frame(0,origin,held:false)
        drag.down(0,origin,0.01)
        for i in 1...90 {
            let pos = CGPoint(x:min(i,60),y:0)
            let heading = i<30 ? -0.52:0.52
            let a = drag.frame(Double(i)/60,pos,held:i<=60,restAngle:heading,item:i<=60 ? kind:nil)
            if i<=65 {
                let anchor = PointerAnchor(pos,CGRect(x:-150,y:-300,width:800,height:600),1,pal:catalog[0],pose:a)
                precondition(anchor.contact(pos,scale:1,amount:1).side == -1 && a.carry?.side == -1)
            }
            if (15...60).contains(i) {
                precondition(a.action == .drag && a.carry?.kind == kind && a.carry?.lift == 1)
                precondition(abs(a.carry!.sway)<0.6)
            }
            if i>=70 { precondition(a.carry == nil) }
        }
    }
    let spin = Motion()
    var point = CGPoint.zero
    var last:Double?
    for i in 0..<360 {
        let yaw = Double(i)*Double.pi/90
        point.x += sin(yaw)*9
        point.y -= cos(yaw)*9
        let pose = spin.frame(Double(i)/60,point,held:false)
        let a = atan2(pose.dx,pose.dy)
        if let last { precondition(abs(atan2(sin(a-last),cos(a-last)))<0.45) }
        last = a
    }
    print("File/text carries, turn continuity and fine tracking at 30, 60 and 120 Hz passed")
}
func validate(_ list:[Pal],samples:Int,eachDirection:Bool = false, directions:Int = 8, actions:[Action] = Action.allCases) {
    let loops = eachDirection ? directions:1
    precondition(!list.isEmpty)
    precondition(Set(list.map(\.id)).count == list.count)
    precondition(Set(list.map(\.name)).count == list.count)
    let powered = list.filter { !$0.power.isEmpty }.map(\.power)
    precondition(Set(powered).count == powered.count && !powered.contains(""))
    precondition(list.filter(\.pokemon).allSatisfy { $0.power.isEmpty && !$0.actions.contains(.special) && $0.actions.contains(.loading) })
    var count = 0
    let width = 168
    let c = CGContext(data:nil,width:width,height:width,bitsPerComponent:8,bytesPerRow:width*4,
        space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    let p = Pen(c)
    c.translateBy(x:84,y:84)
    let pixels = c.data!.assumingMemoryBound(to:UInt8.self)
    var clipped = Set<String>(), still = Set<String>()
    for pal in list {
        precondition(pal.id.range(of:"^[a-z0-9-]+$",options:.regularExpression) != nil)
        for action in actions where pal.actions.contains(action) {
            count += samples*loops
            var hashes = Array(repeating:Set<UInt64>(),count:loops)
            for n in 0..<(samples*loops) {
                c.clear(CGRect(x:-84,y:-84,width:168,height:168))
                let frame = n/loops
                let pose = Pose.sample(action,Double(frame)/Double(samples),angle:Double(n%directions)*2*Double.pi/Double(directions))
                p.group { pal.draw(p,pose) }
                var h:UInt64 = 0, area = 0
                for i in 0..<(width*width) {
                    let j = i*4, alpha = pixels[j+3]
                    guard alpha>12 else { continue }
                    if i%width < 4 || i%width>=164 || i/width<4 || i/width>=164 {
                        clipped.insert(pal.id+"/"+action.rawValue)
                    }
                    h = (h &* 31) &+ UInt64(pixels[j]) &+ UInt64(alpha) &+ UInt64(i)
                    area += 1
                }
                precondition(area>300,"Empty frame for \(pal.id)")
                hashes[n%loops].insert(h)
            }
            for (angle,frames) in hashes.enumerated() where frames.count<2 {
                still.insert(pal.id+"/"+action.rawValue+"@"+String(angle*360/directions))
            }
        }
    }
    print("Rendered \(count) frames for \(list.count) pals. Clipped: \(clipped.sorted()). Static: \(still.sorted())")
    if !clipped.isEmpty || !still.isEmpty { exit(2) }
}

func checkStrides() {
    checkDesktopMovement()
    checkGaitChanges()
    checkPointerResponse()
    checkDirectTracking()
    for gait in Gait.allCases {
        for run in [0.0,1.0] {
            for front in [false,true] {
                for side in [-1.0,1.0] {
                    var travel = Travel(weight:1,fast:run)
                    var prev = gait.foot(travel,front,side)
                    var support = 0, air = 0
                    for i in 1...600 {
                        travel.cycle = Double(i)/600
                        let now = gait.foot(travel,front,side)
                        precondition(now.y >= 0 && abs(now.z-prev.z)<0.3 && abs(now.y-prev.y)<0.45)
                        if now.y==0 && prev.y==0 {
                            precondition(now.z < prev.z,"Backward paw slip")
                            support += 1
                        }
                        if now.y>1 { air += 1 }
                        prev = now
                    }
                    precondition(support>100 && air>80)
                }
            }
        }
    }
    let motion = Motion()
    var x = 0.0, phase = 0.0
    var seen = Set<Action>()
    for i in 0...150 {
        x += i<30 ? 3 : i<85 ? 20 : 0
        let p = motion.frame(Double(i)/60,CGPoint(x:x,y:0),held:false)
        let step = p.travel!
        let delta = (step.cycle-phase+1).truncatingRemainder(dividingBy:1)
        precondition(delta < 0.06,"Phase reset")
        seen.insert(p.action); phase = step.cycle
        if i==150 { precondition(step.weight < 0.001 && p.action == .idle) }
    }
    precondition(seen.isSuperset(of:[.walk,.run,.idle]))
    print("Six gait cycles, ground contacts, continuous acceleration and settling passed")
}

func checkClickDirection() {
    for fps in [30,60,120] {
        for d in 0..<24 {
            let yaw = Double(d)*Double.pi/12
            for button in 0...2 {
                let m = Motion()
                var point = CGPoint.zero
                var last = Pose.sample(.idle)
                for i in 0...fps/2 {
                    let step = 680/Double(fps)
                    point.x += step*sin(yaw)
                    point.y -= step*cos(yaw)
                    last = m.frame(Double(i)/Double(fps),point,held:false,focus:i>fps/3)
                }
                let expected = atan2(0.72*sin(yaw),cos(yaw))
                precondition(last.dx*sin(expected)+last.dy*cos(expected)>0.998,"Control changed heading")
                m.down(button,point,0.501)
                var peak = 0.0
                for i in 1...fps/3 {
                    let a = m.frame(0.5+Double(i)/Double(fps),point,held:button==0,focus:i%2==0)
                    precondition(hypot(a.dx-last.dx,a.dy-last.dy)<0.00001,"Click changed heading")
                    let travel = a.travel!
                    peak = max(peak,travel.impact)
                    precondition(travel.impact <= travel.press && travel.padPressure <= 1.44)
                    if i == fps/3 { precondition(travel.impact < 0.01,"Late impact on hold") }
                }
                precondition(peak > 0.8,"Skipped tap impact")
            }
        }
        for sign in [-1.0,1.0] {
            for held in [true,false] {
                let m = Motion()
                var count = 0, active = false
                for i in 0...4*fps {
                    let t = Double(i)/Double(fps)
                    let a = min(t,1.5)*sign*4*Double.pi/1.5
                    let pose = m.frame(t,CGPoint(x:65*cos(a),y:65*sin(a)),held:held && t<1.5)
                    if pose.love != nil && !active { count += 1; precondition(t>=1.6) }
                    active = pose.love != nil
                }
                precondition(count == (held ? 0:1))
            }
        }
    }
    print("216 directional clicks and 12 circle or drag sequences passed")
}

func checkRolls() {
    let origin = CGPoint.zero
    for fps in [30.0,60.0,120.0] {
        for direction in [1.0,-1.0] {
            let m = Motion()
            _ = m.frame(0,origin,held:false)
            var stroke = RollClock()
            stroke.push(direction*40,at:0)
            stroke.advance(0.060)
            precondition(stroke.low>0 && stroke.phase==0)
            stroke.advance(0.135)
            precondition(stroke.low==1 && stroke.slide*direction>0)
            stroke.advance(0.55)
            let height = stroke.low
            stroke.push(direction*12,at:0.55)
            precondition(abs(stroke.low-height)<1e-8)
            stroke.advance(1.6)
            precondition(stroke.slide==0)
            m.scroll(0,0.001)
            m.scroll(1,0.002,momentum:true)
            precondition(m.frame(0.003,origin,held:false).action == .idle)
            m.scroll(direction,0.01)
            let first = m.frame(0.01+0.25*Action.scroll.duration,origin,held:false)
            precondition(first.action == .scroll && first.u>0 && first.u<1 && (first.u<0.5)==(direction>0))
            let end = m.frame(0.01+0.61,origin,held:false)
            precondition(end.action == .idle)
            var prior = 0.0, total = 0.0
            for i in 0...Int(fps*3.0) {
                let t = Double(i)/fps
                if t<=1.20 { m.scroll(direction,t+1,momentum:i>0) }
                let pose = m.frame(t+1,origin,held:false)
                let now = FloorRoll(pose).angle
                let step = atan2(sin(now-prior),cos(now-prior))
                precondition(step*direction >= -0.00001 && abs(step)<0.69,"Skipped or reversed scroll frame")
                total += step
                prior = now
            }
            let rolls = total/(2*Double.pi)
            precondition(rolls*direction>=2-0.001 && abs(rolls-rolls.rounded())<0.0001 && m.action == .idle)
            let r = Motion()
            _ = r.frame(0,origin,held:false)
            var flipped = false
            prior = 0
            for i in 0...Int(fps*1.8) {
                let t = Double(i)/fps
                if i==0 { r.scroll(direction,t) }
                if i==Int(fps*0.28) { r.scroll(-direction,t) }
                let pose = r.frame(t,origin,held:false)
                let now = FloorRoll(pose).angle
                let step = atan2(sin(now-prior),cos(now-prior))
                precondition(abs(step)<0.69,"Discontinuous wheel reversal")
                flipped = flipped || step*direction < -0.01
                prior = now
            }
            precondition(flipped && r.action == .idle)
            r.scroll(direction,2)
            _ = r.frame(2.1,origin,held:false)
            r.down(0,origin,2.11)
            r.scroll(direction,2.12,momentum:true)
            precondition(r.frame(2.13,origin,held:true).action == .left)
            let drag = CGPoint(x:14,y:7)
            r.scroll(-direction,2.14)
            precondition(r.frame(2.15,drag,held:true,item:.file).action == .drag)
        }
    }
    for degrees in stride(from:-180,through:180,by:5) {
        let yaw = Double(degrees) * .pi/180
        for i in 0..<60 {
            let a = Pose.sample(.scroll,Double(i)/60,angle:yaw)
            let roll = FloorRoll(a)
            precondition(abs(roll.angle-a.phase)<0.00001 && roll.drift == 0)
            precondition(abs(roll.axis+FloorRoll.heading)<0.00001)
        }
    }
    for hz in [30,60,120] {
        var slow = RollClock(), fast = RollClock()
        var prev = 0.0
        for i in 0..<(hz*4) {
            let t = Double(i)/Double(hz)
            slow.push(60/Double(hz),at:t); fast.push(1500/Double(hz),at:t)
            if i>hz {
                let delta = (fast.phase-prev+1).truncatingRemainder(dividingBy:1)
                precondition(delta*Double(hz)>2.4 && delta*Double(hz)<2.71)
            }
            prev = fast.phase
        }
        precondition(slow.active && fast.active)
    }
    print("Up, down, momentum, reversal, landing and click interruption passed at 30, 60 and 120 Hz")
}

private func checkDesktopMovement() {
    let screen = CGRect(x:0,y:0,width:1600,height:900)
    var plants = 0
    for fps in [30,60,120] {
        for pal in catalog {
            for (scale,sx,sy) in [(0.5,64.0,0.0),(1.0,64.0,0.0),(1.0,0.0,51.0),(1.0,51.0,51.0)] {
                let motion = Motion()
                var ground = GroundTrack(), tracking = PointerTracking()
                var planted:CGPoint?
                for index in 0...3*fps {
                    let now = Double(index)/Double(fps)
                    let pt = CGPoint(x:500+sx*scale*now,y:540-sy*scale*now)
                    let shown = tracking.update(pt,now)
                    var a = motion.frame(now,pt,held:false,scale:scale)
                    let anchor = PointerAnchor(shown,screen,scale,pal:pal,movement:tracking.movement,pose:a)
                    ground.apply(&a,anchor,scale:scale,pal:pal)
                    guard index>2*fps else { continue }
                    let step = Gait.trot.foot(a.travel!,true,1)
                    let x = anchor.center.x+scale*(step.z*a.dx+step.lateral*a.dy)
                    let y = anchor.center.y-scale*0.30*(step.z*a.dy-step.lateral*a.dx)
                    if let planted, step.y == 0 {
                        let drift = hypot(x-planted.x,y-planted.y)
                        precondition(drift<0.02,"Ground drift \(pal.id), \(fps) Hz, scale \(scale), \(drift)")
                        plants += 1
                    }
                    planted = step.y == 0 ? CGPoint(x:x,y:y):nil
                }
            }
            var fit = MenuFit()
            let point = CGPoint(x:610,y:892)
            for index in 0...2*fps {
                let t = Double(index)/Double(fps)
                let scale = fit.update(t<1 && !(0.7..<0.78).contains(t),t)
                if t>0.5 && t<1.05 { precondition(scale == 0.76) }
                if t>1.8 { precondition(scale == 1) }
                let a = PointerAnchor(point,screen,scale,pal:pal)
                let r = a.contact(point,scale:scale,amount:1)
                precondition(abs(a.x-r.x)<1e-6 && abs(a.y-r.y)<1e-6)
                var yarn = Carry(kind:.toy,lift:1,sway:0,beat:0,side:1)
                yarn.holdBall(at:r,dx:0,dz:1)
                precondition(abs(hypot(yarn.grip.0-r.x,yarn.grip.1-r.y)-16.5)<1e-6)
            }
        }
    }
    precondition(plants>1000)
    let drag = Motion()
    _ = drag.frame(0,.zero,held:false)
    drag.down(0,.zero,0.01)
    for i in 1...40 {
        let pt = CGPoint(x:0.7*Double(i),y:Double(i))
        _ = drag.frame(Double(i)/60,pt,held:true)
    }
    let end = CGPoint(x:28,y:40)
    let angle = drag.frame(0.7,end,held:true).carry!.rotation
    precondition(abs(angle)>0.1 && drag.frame(0.78,end,held:true).carry!.rotation == angle)
    let back = drag.frame(0.8,CGPoint(x:27.3,y:39),held:true).carry!.rotation
    precondition(back<angle)
    for i in 0...150 {
        let now = 0.82+Double(i)/60
        drag.systemEvent(now,busy:false,volume:i==0,level:0.5625)
        let a = drag.frame(now,end,held:i<105)
        if i<105 { precondition(a.action == .drag) }
        if i==150 { precondition(a.action == .volume && a.outputLevel == 0.5625) }
    }
    drag.systemEvent(3.35,busy:false,volume:true,level:0)
    let muted = drag.frame(3.35,CGPoint(x:50,y:40),held:false)
    precondition(muted.outputLevel == 0 && muted.volumePhase != nil)
    print("Checked \(plants) stance intervals, menu fit, two-paw grip, toy reversal and deferred volume")
}

// Replay the same screen-space paths at different display rates. Neither
// foreshortening nor packets arriving in batches should choose the gait.
private func checkGaitChanges() {
    let screen = CGRect(x:0,y:0,width:3000,height:1600)
    var count = 0
    for fps in [30,60,120] {
        let dt = 1.0/Double(fps)
        for pal in catalog {
            for scale in [0.28,0.5,1.0] {
                for path in 0...4 {
                    let motion = Motion()
                    var track = GroundTrack(), tracking = PointerTracking()
                    var point = CGPoint(x:500,y:710)
                    var last = 0.0, changes = 0, running = false, phase = 0.0
                    var rates = [Double]()
                    for i in 0..<4*fps {
                        let t = Double(i)*dt
                        switch path {
                        case 0: point = CGPoint(x:500+30*cos(t*3),y:710+30*sin(t*3))
                        case 1: if i%(fps/15)==0 { point.x += 6 }
                        case 2: point.x += (143+58*sin(19*t))*dt
                        case 3: point.x += (t<1 || t>=3 ? 72:325)*dt
                        default: point.x += [40.0,90,150,210][i/fps]*dt
                        }
                        let shown = tracking.update(point,t)
                        var a = motion.frame(t,point,held:false,scale:scale)
                        let anchor = PointerAnchor(shown,screen,scale,pal:pal,movement:tracking.movement,pose:a)
                        track.apply(&a,anchor,scale:scale,pal:pal)
                        let travel = a.travel!
                        if (i>0 && a.action == .run) != running {
                            changes += 1
                            running.toggle()
                        }
                        precondition(abs(travel.fast-last)<7.3*dt)
                        if path != 3 { precondition(travel.fast == 0) }
                        if path == 3 && t>1.6 && t<3 { precondition(travel.fast == 1) }
                        let rate = (travel.cycle-phase+1).truncatingRemainder(dividingBy:1)/dt
                        precondition(rate<4.22)
                        if path == 1 && t>1 { precondition(rate>1 && rate<3.7) }
                        if path == 4 && i%fps == fps-1 { rates.append(rate) }
                        phase = travel.cycle
                        last = travel.fast
                    }
                    if path == 4 {
                        for (slow,quick) in zip(rates,rates.dropFirst()) {
                            precondition(quick > slow+0.06,"Walk failed to quicken for \(pal.id) at \(scale) • \(rates)")
                        }
                    }
                    precondition(changes == (path == 3 ? 2:0) && last == 0)
                    count += 1
                }
            }
        }
    }
    print("Gait stability passed on \(count) circle, burst, uneven walk, sprint and acceleration traces")
}

private func checkPointerResponse() {
    let screen=CGRect(x:0,y:0,width:1600,height:960)
    let home=CGPoint(x:420,y:490)
    for fps in [30,60,120] {
        for pal in catalog {
            for mode in 0...3 {
                let m=Motion()
                var response=PointerResponse(), tracking=PointerTracking()
                for i in 0...2*fps {
                    let t=Double(i)/Double(fps)
                    let x=min(730,max(0,t-0.2)*4800)
                    let pos=CGPoint(x:home.x+x,y:home.y)
                    if mode==1 && i==fps/2 { m.down(0,pos,t) }
                    if mode==2 && i==1 { m.down(0,pos,t) }
                    let shown=tracking.update(pos,t)
                    let (a,anchor)=response.frame(m,t,pos,shown,screen,pal,0.5,tracking.movement,held:mode==2,
                                                 focus:false,menu:mode==3)
                    precondition(a.action != .dizzy && a.action != .gentle)
                    precondition(hypot(pos.x-anchor.center.x,pos.y-anchor.center.y)<26)
                    if mode==1 && i==fps/2 { precondition(a.action == .left) }
                    if mode==2 && i==fps { precondition(a.action == .drag) }
                }
            }
            if pal.id=="dex-092" { continue }
            for size in [0.28,0.5,1.0] {
                for sign in [-1.0,1.0] {
                    let m=Motion()
                    var response=PointerResponse(), tracking=PointerTracking()
                    var plant=0.0, previous=0.0
                    for i in 0...2*fps {
                        let t=Double(i)/Double(fps)
                        let reverse=min(12,max(0,t-1)*72)*size+max(0,t-1.25)*75
                        let pos=CGPoint(x:home.x+sign*(min(t,1)*145-reverse),y:home.y)
                        let shown=tracking.update(pos,t)
                        let (a,anchor)=response.frame(m,t,pos,shown,screen,pal,size,tracking.movement,held:false,focus:false)
                        let x=sign*anchor.center.x
                        if i==fps { plant=x }
                        if t>1 {
                            precondition(x<=previous+0.001,"Backstep on \(pal.id) at \(t)")
                            if t>=1.2 { precondition(x<plant-4*size) }
                        }
                        if i==2*fps { precondition(a.dx*sign < -0.96 && x<plant-18) }
                        previous=x
                    }
                }
            }
        }
    }
    print("Continuous reversals, fast sweeps and drag checks passed")
}

// Move through the old head-only range, stop, then tap. Check the visible
// center each frame, including when the shoulders are still turning.
private func checkDirectTracking() {
    let screen=CGRect(x:0,y:0,width:1600,height:960)
    var count=0
    for pal in catalog {
        for fps in [30,60,120] {
            for size in [0.28,0.5,1.0] {
                for direction in 0..<8 {
                    let angle=Double(direction)*Double.pi/4
                    let x=sin(angle), y=cos(angle)
                    let m=Motion()
                    var response=PointerResponse(), tracking=PointerTracking(), ground=GroundTrack()
                    var previous:PointerAnchor?
                    var foot:Double?
                    var weight=0.0
                    for i in 0...fps {
                        let t=Double(i)/Double(fps)
                        let d=min(24,t*60)
                        let pos=CGPoint(x:510+d*x*size,y:510-d*y*size)
                        let shown=tracking.update(pos,t)
                        let button=direction%3
                        if i==fps*3/4 { m.down(button,pos,t) }
                        var (a,anchor)=response.frame(m,t,pos,shown,screen,pal,size,tracking.movement,
                                                      held:button==0 && i>=fps*3/4,focus:false)
                        ground.apply(&a,anchor,scale:size,pal:pal)
                        precondition(a.gaze == .zero && anchor.tracked==shown)
                        if let prior=previous {
                            let dx=anchor.center.x-prior.center.x, dy=prior.center.y-anchor.center.y
                            let step=hypot(shown.x-prior.tracked.x,shown.y-prior.tracked.y)
                            precondition(dx*x+dy*y>=0.45*step-0.0001,"Delayed movement on \(pal.id)")
                            precondition(hypot(dx,dy)<=1.55*step+0.0001,"Drift on \(pal.id)")
                        }
                        if i>=fps*3/4 {
                            if foot==nil { foot=anchor.paw }
                            precondition(anchor.paw==foot)
                            let contact=anchor.contact(pos,scale:size,amount:1)
                            precondition(hypot(contact.x,contact.y)<53)
                        }
                        if d<16 { weight=max(weight,a.travel!.weight) }
                        previous=anchor
                    }
                    precondition(weight>0.08,"Missing small steps on \(pal.id) \(size) \(fps) \(direction) \(weight)")
                    count+=1
                }
            }
        }
    }
    print("Checked \(count) direct paths, including tiny moves, diagonals, stops and planted clicks")
}

func checkTyping() {
    precondition(TypingProbe.accepts("AXTextArea",nil))
    precondition(TypingProbe.accepts("AXTextField",true))
    precondition(!TypingProbe.accepts("AXTextField",false))
    precondition(!TypingProbe.accepts("AXButton",nil))
    let screens = [CGRect(x:0,y:0,width:1440,height:876),CGRect(x:-1200,y:-350,width:1200,height:940)]
    let field = CGRect(x:100,y:400,width:500,height:80)
    let goal = TypingPerch.destination(field,900,screens,0.5)!
    precondition(goal.x>field.midX && goal.x<field.maxX && goal.y==519.5)
    for scale in [0.28,0.5,1] {
        let other = TypingPerch.destination(CGRect(x:-180,y:300,width:180,height:120),900,screens,scale)!
        precondition(other.x <= -53*scale && other.y <= 590-61*scale)
    }
    precondition(TypingPerch.destination(CGRect(x:1800,y:400,width:90,height:40),900,screens,1)==nil)
    for hz in [30,60,120] {
        var perch = TypingPerch()
        let home = CGPoint(x:44,y:36)
        var last = home
        for i in 0..<hz {
            let step = perch.frame(Double(i)/Double(hz),home,goal,reduced:false)!
            precondition(step.0.x>=last.x && step.0.x<=goal.x && step.1<=1)
            last = step.0
        }
        precondition(hypot(goal.x-last.x,goal.y-last.y)<0.01)
        for i in hz..<(hz*2) {
            _ = perch.frame(Double(i)/Double(hz),home,nil,reduced:false)
        }
        precondition(!perch.visible)
        precondition(perch.frame(2,home,goal,reduced:true)?.0==goal)
    }
    var slow = KeyBeats(), fast = KeyBeats()
    for i in 0..<15 {
        slow.strike(Double(i)*0.4)
        fast.strike(Double(i)*0.07)
    }
    precondition(slow.duration>0.30 && fast.duration<0.12)
    precondition(fast.pose(1.5,catalog[0],1).love != nil)
    fast.strike(3)
    precondition(abs(fast.duration-0.205)<0.005)
    var beats = KeyBeats()
    beats.strike(1)
    beats.strike(1.13)
    for pal in catalog {
        let first = beats.pose(1.07,pal,1), second = beats.pose(1.20,pal,1)
        precondition(first.typing!.left>0.9 && second.typing!.right>0.9)
        precondition(first.typing!.right==0 && second.typing!.left<0.05)
        for frame in 0..<30 {
            let sample = beats.pose(1+Double(frame)/60,pal,1)
            _ = bitmap(160,160) { p in
                p.group(80,80) { pal.draw(p,sample) }
                let pixels = p.c.data!.assumingMemoryBound(to:UInt8.self)
                for x in 0..<160 {
                    for y in [0,159] {
                        precondition(pixels[(y*160+x)*4+3]==0 && pixels[(x*160+y)*4+3]==0)
                    }
                }
            }
        }
    }
    print("Text-field placement, secondary screen, return, alternate key strokes and \(catalog.count*30) typing frames passed")
}
