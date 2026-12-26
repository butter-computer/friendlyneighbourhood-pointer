import AppKit

// All event inputs are expressed in monotonic seconds and logical screen points.
final class Motion {
    private(set) var action = Action.idle
    private var start = 0.0, lastMove = -100.0, lastInput = 0.0, lockUntil = 0.0
    private var position: CGPoint?, press: CGPoint?, last = 0.0
    // Heading follows recent net displacement. Tiny reversals cancel before
    // reaching the spine, while rapid strokes keep the original response.
    private var stroke = SIMD2<Double>.zero
    private var velocity = 0.0, angle = 0.48, target = 0.48
    private var path = [(Double,CGPoint)](), nextShake = 0.0
    private var circles = CircleLove()
    private var loveAt = -100.0
    private var repeatTap = -Double.infinity, lastTap:CGPoint?
    private var putDown = -Double.infinity
    private var travel = Travel()
    private var carried:DragKind?
    private var lift = 0.0, sway = 0.0, swayVelocity = 0.0
    private var steering = 0.0
    private var toyAngle = 0.0
    private var toyAxis = SIMD2<Double>(1,0)
    private var outputLevel:Double?
    private var volumeStart = -Double.infinity
    private var pendingVolume = -Double.infinity
    private var plantedSide:Double?
    private var wheel = RollClock()
    private var pressedAt = 0.0
    private(set) var serial = 0
    private func set(_ next:Action,_ now:Double,_ restart:Bool = false) {
        if next == action && !restart { return }
        action = next
        start = now
        serial += 1
    }
    func scroll(_ delta:Double,_ now:Double,momentum:Bool = false) {
        guard delta.isFinite, abs(delta)>=0.1, press == nil,
              !momentum || action == .scroll else { return }
        if action != .scroll {
            wheel = RollClock()
            set(.scroll,now)
        }
        wheel.push(delta,at:now)
        lastInput = now
        path.removeAll()
        circles.reset()
    }
    func trigger(_ next:Action,_ now:Double) {
        if next == .scroll { scroll(1,now); return }
        lastInput = now
        set(next, now, true)
        lockUntil = now+next.duration
    }
    // System feedback never takes a planted paw away from a user gesture.
    func systemEvent(_ now:Double,busy:Bool,volume:Bool,level:Double? = nil) {
        outputLevel = level
        if volume || (press != nil && pendingVolume.isFinite) { pendingVolume = now }
        guard press == nil, lift == 0, ![.left,.right,.both,.drag,.hold,.release,.scroll,.dizzy,.gentle].contains(action) else { return }
        // A system slider changes while its thumb is being dragged.
        // Coalesce repeated updates, then react once the paw is free.
        if now-pendingVolume < 1.05 && (action != .volume || now-start > 0.54) {
            pendingVolume = -.infinity
            volumeStart = now
            trigger(.volume,now)
        } else if busy && action != .volume && now-lastMove > 0.12 {
            if action != .loading { trigger(.loading,now) }
            lastInput = now
            lockUntil = max(lockUntil,now+0.12)
        }
    }
    func down(_ button:Int, _ pos:CGPoint,_ now:Double) {
        if button == 0, let tap = lastTap, now-pressedAt<0.32, hypot(tap.x-pos.x,tap.y-pos.y)<6 {
            repeatTap = now
        }
        lastTap = button==0 ? pos:nil
        plantedSide = nil
        press = button == 0 ? pos:nil
        // Stop the pending turn at the displayed angle. A drag can steer
        // again once it clears the click slop.
        target = angle
        steering = 0
        stroke = .zero
        circles.reset()
        path.removeAll()
        pressedAt = now
        trigger(button == 0 ? .left : button == 1 ? .right : button == 2 ? .both : .special,now)
    }
    func frame(_ now:Double,_ point:CGPoint, held:Bool, restAngle:Double = 0.52, focus:Bool = false, item:DragKind? = nil,scale:Double = 1) -> Pose {
        let dt = max(0.001,min(0.1,now-last))
        last = now
        if action == .scroll {
            wheel.advance(now)
            lockUntil = wheel.active ? .infinity:now
        }
        let prev = position ?? point
        if position == nil { lastInput = now; start = now }
        let x = point.x-prev.x, y = prev.y-point.y
        position = point
        let dist = hypot(x,y)
        if circles.update(point,now,held:held || press != nil) {
            loveAt = now
            path.removeAll()
        }
        velocity += (min(2400,dist/dt)-velocity)*(1-exp(-dt*20))
        let quick = min(1,max(0,(velocity-110)/320))
        // Don't make a reversal first pay off the previous direction's
        // momentum. The same noise threshold still applies in either direction.
        let following = !held && [.idle,.walk,.run].contains(action)
        if following && x*stroke.x+y*stroke.y < -0.6*dist*hypot(stroke.x,stroke.y) {
            stroke = .zero
        }
        stroke = stroke*exp(-dt*(8.33+28*quick))+SIMD2(x,y)
        let travelDistance = hypot(stroke.x,stroke.y)
        if dist > 0.001 && (dist>0.5 || travelDistance>1.5*max(0.7,scale)) {
            if action == .sleep || action == .lieDown { trigger(.wake,now) }
            if action == .stretch || action == .loading || action == .volume { lockUntil = now }
            lastMove = now
            lastInput = now
            if travelDistance>2.6 {
                // The camera sees only 30% of the depth axis. Compensate part
                // of that foreshortening without a sudden flip at a diagonal.
                // A tiny correction must not authorize an entire about-face
                // once the pointer stops. Spend only the distance travelled
                // this frame, increasing the turn allowance on longer strokes.
                let bearing = atan2(0.72*stroke.x,stroke.y)
                var arc = atan2(sin(bearing-target),cos(bearing-target))
                if following && abs(arc)>2.94 && sin(target)*arc>0 {
                    arc -= 2*Double.pi*(arc>0 ? 1:-1)
                }
                let momentum = min(1,max(0,(travelDistance-3)/10))
                let steer = following ? 0.15*min(1,max(0,(travelDistance-4)/3)):0
                let limit = dist*(0.018+0.105*momentum+steer+0.18*quick)
                target += min(limit,max(-limit,arc))
            }
            if !held && press == nil && ![.scroll,.left,.right,.both,.release].contains(action) && now >= nextShake {
                path.removeAll { now-$0.0 > 0.56 }
                if path.isEmpty { path.append((now-dt,prev)) }
                path.append((now,point))
                // Count substantial alternating strokes, ignoring trackpad jitter.
                var dir:Pt = (0,0), changes = 0, length = 0.0
                var pivot = path[0].1
                for (_,q) in path {
                    let vx = q.x-pivot.x, vy = q.y-pivot.y
                    let d = hypot(vx,vy)
                    if d < 12 { continue }
                    if (dir.0*vx+dir.1*vy)/d < -0.65 { changes += 1 }
                    dir = (vx/d,vy/d); length += d; pivot = q
                }
                if changes>=3 && length>85 {
                    trigger(length>350 ? .dizzy : .gentle,now)
                    steering = 0
                    circles.reset()
                    path.removeAll(); nextShake = lockUntil+0.25
                }
            }
        }
        if !held {
            // An intentional, still hold is a pet. Never reward text or file drags.
            if press != nil && action == .hold && now-pressedAt>=1.1 { loveAt = now }
            if action == .drag && lift>0.9 { putDown = now }
            if press != nil && (action == .drag || action == .hold) { trigger(.release,now) }
            press = nil
        }
        if let from = press, item != nil || action == .drag || hypot(point.x-from.x,point.y-from.y)>5 {
            set(.drag,now); lastInput = now; lockUntil = now
        } else if press != nil && now-pressedAt>0.35 {
            set(.hold,now); lastInput = now; lockUntil = now
        } else if now>=lockUntil {
            if now-lastMove<0.092 {
                set(velocity > (action == .run ? 510 : 770) ? .run : .walk, now)
            } else {
                let rest = now-lastInput
                if rest>15 { set(.sleep,now) }
                else if rest>9 { set(.lieDown,now) }
                else if rest>=6.5 && rest<6.5+Action.stretch.duration { set(.stretch,now) }
                else { set(rest>4 ? .sit:.idle,now) }
                if rest>0.7 && !focus {
                    stroke = .zero
                    let back = atan2(sin(restAngle-target),cos(restAngle-target))
                    target += back*(1-exp(-dt*10))
                }
            }
        }
        // Hover is a reach, never a request to change direction. Lock only
        // while planting the paw. Suppress the final few points of drift
        // from a button-down, then follow intentional travel normally.
        let planting = [.left,.right,.both,.hold].contains(action)
        if action == .scroll {
            target = FloorRoll.heading
        } else if planting && (press != nil || now-pressedAt < 0.14 || dist < 0.5 && now-lastMove>0.09) {
            target = angle
            steering = 0
        }
        // Once the shake is recognized, the rig supplies the oscillation.
        // Following each raw reversal as well would spin the anchor twice.
        if action == .gentle || action == .dizzy {
            let back = atan2(sin(restAngle-angle),cos(restAngle-angle))
            target = angle + back*(1-exp(-dt*8))
        }
        let heading = target
        // Follow the short arc through ±pi. A low-pass on angular speed lets
        // the head lead, followed by the spine and then the tail.
        let delta = atan2(sin(heading-angle),cos(heading-angle))
        let turnRate = action == .scroll ? 26:9+5*quick
        let limit = action == .scroll ? 22:6+24*quick
        let desired = max(-limit,min(limit,delta*turnRate))
        steering += (desired-steering)*(1-exp(-dt*34))
        let step = steering*dt
        angle += step*delta>=0 && abs(step)>abs(delta) ? delta:step
        if abs(delta)<0.0001 { steering = 0 }
        let t = now-start
        let moving = now-lastMove < 0.065 && ![.sleep,.sit,.lieDown,.stretch,.scroll,.dizzy,.special,.gentle].contains(action)
        travel.advance(dt:dt,speed:velocity,turn:steering/12,moving:moving,active:action,progress:t/action.duration)
        let f = t/action.duration
        if action == .scroll { travel.rest = wheel.low }
        var pose = Pose(action:action,time:now,t:t,u:action == .scroll ? wheel.phase : action.loops ? f-floor(f) : min(1,f),
                    dx:sin(angle),dy:cos(angle),speed:min(1,velocity/1100),travel:travel)
        if action == .scroll { pose.rollOffset = wheel.slide }
        // A plain drag gets the selected pal’s toy. Give the drag pasteboard time
        // to offer an actual document or text before picking up the toy.
        let object:DragKind? = item ?? (action == .drag && t>0.14 ? .toy:nil)
        let carrying = action == .drag && held && object != nil
        // Crossing the left screen margin moves the target continuously.
        // Keep the same paw planted until the hand and file have retracted.
        if planting || action == .drag {
            if plantedSide == nil { plantedSide = restAngle<0 ? -1:1 }
        } else if !focus && lift == 0 && action != .release {
            plantedSide = nil
        }
        pose.outputLevel = outputLevel
        // If walking resumes mid-reaction, finish the sound waves without
        // interrupting footwork or a new click.
        let elapsed = now-volumeStart
        if elapsed >= 0 && elapsed < Action.volume.duration && [.walk,.run,.idle].contains(action) {
            pose.volumePhase = elapsed/Action.volume.duration
        }
        pose.plantedSide = plantedSide
        if carrying { carried = object }
        lift = max(0,min(1,lift+dt*(carrying ? 7.2:-8.5)))
        if let kind = carried, lift>0 {
            if kind == .toy {
                // Follow the local tangent, retaining the spin direction
                // around a bend and reversing it when the user doubles back.
                let v = SIMD2<Double>(x,y)
                let sign = x*toyAxis.x+y*toyAxis.y < 0 ? -1.0:1.0
                if dist>0.01 { toyAxis = v*(sign/dist) }
                let distance = sign*dist/max(0.28,scale)
                toyAngle += max(-dt*15,min(dt*15,distance/9.5))
                toyAngle = toyAngle.truncatingRemainder(dividingBy:2*Double.pi)
            }
            let pull = max(-0.34,min(0.34,stroke.x/108))
            let n = max(1,Int(ceil(dt*120)))
            let h = dt/Double(n)
            for _ in 0..<n {
                swayVelocity += ((pull-sway)*285-21*swayVelocity)*h
                sway += swayVelocity*h
            }
            let beat = sin(travel.cycle*2*Double.pi)*travel.weight
            pose.carry = Carry(kind:kind,lift:lift*lift*(3-2*lift),sway:sway+0.07*beat,beat:1.3*beat,side:plantedSide ?? 1)
            pose.carry?.rotation = toyAngle
        } else {
            toyAngle = 0; toyAxis = SIMD2(1,0)
            carried = nil; sway = 0; swayVelocity = 0
        }
        // Secondary motion never changes the cursor hotspot or planted paw.
        if action == .left && now-repeatTap<0.31 {
            let bounce = sin(.pi*(now-repeatTap)/0.31)
            pose.gaze.y = 0.20*bounce*bounce
        } else if action == .release && now-putDown<Action.release.duration {
            pose.gaze.y = -0.20*sin(.pi*pose.u)
            pose.gaze.x = 0.13*sin(pose.phase)
        } else if action == .hold && now-pressedAt>0.65 {
            let elapsed = now-pressedAt-0.65
            pose.gaze.y = 0.12*sin(5*elapsed)
            pose.gaze.x = 0.09*sin(3*elapsed)
        }
        pose.push = SIMD2(x,y)*(4.1/160/dt)
        let love = (now-loveAt)/Action.gentle.duration
        if love>=0 && love<1 { pose.love = love }
        return pose
    }
}

// Filter just the rendered position. Hit testing, drag thresholds and contact
// continue to use the original event coordinates.
struct PointerTracking {
    private var raw:CGPoint?, filtered = CGPoint.zero
    private var trend = SIMD2<Double>.zero
    private(set) var movement = 0.0
    private var last = 0.0

    mutating func update(_ point:CGPoint,_ time:Double)->CGPoint {
        let dt = time-last
        defer { raw = point; last = time }
        guard let raw, dt>0, dt<0.1 else {
            filtered = point
            trend = .zero
            movement = 0
            return point
        }
        // Opposing one-pixel corrections cancel before shifting the body.
        let v = SIMD2<Double>(point.x-raw.x,point.y-raw.y)/dt
        let capped = v*min(1,560/max(1,hypot(v.x,v.y)))
        trend += (capped-trend)*(1-exp(-dt*24))
        let u = min(1,max(0,(hypot(trend.x,trend.y)-18)/145))
        movement += (u*u*(3-2*u)-movement)*(1-exp(-dt*16))
        let speed = hypot(point.x-raw.x,point.y-raw.y)/dt
        let dx = filtered.x-point.x, dy = filtered.y-point.y
        // At a reversal the filter can already be ahead of the pointer in
        // the new direction. Never finish a step in the old direction.
        if dx*v.x+dy*v.y>0 { return filtered }
        let distance = hypot(dx,dy)
        let lag = min(exp(-dt*36)*max(0,1-speed/180),1.25/max(0.001,distance))
        filtered = distance<0.04 ? point : CGPoint(x:point.x+dx*lag,y:point.y+dy*lag)
        return filtered
    }
}
