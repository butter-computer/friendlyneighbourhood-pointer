import Foundation

// All feet, the spine and the tail share a single stride clock. Gait changes
// interpolate the two *poses*, never the circular phase of an individual foot.
struct Travel {
    var cycle = 0.0
    var groundCycle = 0.0 // model-space distance covered in one complete stride
    var crossStep = 0.0
    var weight = 0.0
    var fast = 0.0
    var bank = 0.0
    var settling = 0.0
    var grip = 0.0
    var sit = 0.0
    var asleep = 0.0
    var rest = 0.0
    var brace = 0.0
    var tension = 0.0
    var extensionPhase = 0.0
    var recoil = 0.0
    var taps = SIMD2<Double>.zero
    var strainRate = 0.0
    var anticipation = 0.0
    var impact = 0.0
    var turnLag = 0.0
    var lean = 0.0
    var leanVelocity = 0.0

    mutating func advance(dt:Double, speed:Double, turn:Double, moving:Bool,
                          active:Action, progress:Double = 0) {
        func damp(_ a:Double, _ b:Double, _ rate:Double) -> Double {
            a + (b-a) * (1-exp(-rate*dt))
        }
        // Preserve the paw's reach if a click turns into a drag mid-stroke.
        taps *= exp(-dt*14)
        let tap = Travel.stroke(active,progress)
        taps = SIMD2(max(tap.paws.x,taps.x),max(tap.paws.y,taps.y))
        anticipation = max(tap.wind,anticipation*exp(-dt*48))
        impact = max(tap.hit,impact*exp(-dt*46))
        let effort = min(1,speed/1150)
        let target = min(1,max(0,(speed-340)/470))
        fast = damp(fast,target,16)
        let oldWeight = weight
        // Ease into the first step instead of bouncing to a third of a stride
        // on every single-pixel correction.
        let stepWeight = min(1,0.34+speed/350)*min(1,speed/100)
        weight = damp(weight,moving ? stepWeight : 0,moving ? 25:19)
        let hz = (0.93+1.28*min(1,speed/420))*(1-fast) + (2.05+1.13*effort)*fast
        cycle = (cycle + dt*hz*min(1,weight*2)).truncatingRemainder(dividingBy:1)
        bank = damp(bank,min(1,max(-1,turn))*weight,17)
        settling = min(1,settling*exp(-dt*16) + max(0,oldWeight-weight)*1.25)
        // Critically damped pickup and a soft spring as the pull slackens.
        let previous = grip
        grip = damp(grip,active == .drag ? 1:0,20)
        brace = damp(brace,active == .hold ? 1:0,15)
        rest = damp(rest,active == .lieDown || active == .sleep ? 1:0,active == .lieDown ? 4.3:10)
        let pull = grip*(0.35+0.65*effort)
        let n = max(1,Int(ceil(dt*120)))
        let h = dt/Double(n)
        turnLag = damp(turnLag,min(1,max(-1,turn)),15)
        for _ in 0..<n {
            leanVelocity += ((bank-lean)*360-29*leanVelocity)*h
            lean += leanVelocity*h
            strainRate += ((pull-tension)*310-24*strainRate)*h
            tension += strainRate*h
        }
        extensionPhase += (weight*effort-extensionPhase)*(1-exp(-dt*9))
        recoil = min(1,recoil*exp(-dt*9)+max(0,previous-grip)*1.5)
        sit = damp(sit,active == .loading ? 0.74 : active == .sit || active == .sleep || active == .lieDown ? 1:0,active == .sit ? 7:13)
        asleep = damp(asleep,active == .sleep ? 1:0,active == .sleep ? 5:14)
    }

    private static func stroke(_ action:Action,_ u:Double) -> (paws:SIMD2<Double>,wind:Double,hit:Double) {
        guard action == .left || action == .right || action == .both else { return (.zero,0,0) }
        // Wind up, plant over roughly two frames at 60 Hz, then relax the
        // pad while the paw is still planted. The hold never replays the hit.
        let plant = ease((u-0.18)/0.095)
        let wind = ease(u/0.145)*(1-plant)
        let hit = plant*(1-ease((u-0.30)/0.18))
        let extent = plant*(1-ease((u-0.50)/0.47))
        let paws = SIMD2(action == .right ? 0:extent,action == .left ? 0:extent)
        return (paws,wind,hit)
    }
    var padPressure:Double { press + 0.44*impact }
    var press:Double { max(taps.x,taps.y) }
    func paw(_ side:Double)->Double { side<0 ? taps.x:taps.y }

    static func preview(_ a:Pose) -> Travel {
        let walking = [.walk,.drag,.run].contains(a.action)
        let waking = a.action == .wake ? 1-ease(a.u*2.8):0
        let down = a.action == .lieDown ? ease(a.u*1.65):0
        let lettingGo = a.action == .release ? 1-ease(a.u*3):0
        let tap = stroke(a.action,a.u)
        return Travel(cycle:a.u,weight:walking ? 1:0,fast:a.action == .run ? 1:0,
                      grip:a.action == .drag ? 1:lettingGo,
                      sit:a.action == .loading ? 0.74 : a.action == .sit ? ease(a.t*2.6) : a.action == .sleep ? 1:max(waking,down),
                      asleep:a.action == .sleep ? ease(a.t*1.65):waking,
                      rest:a.action == .scroll ? 1:a.action == .sleep ? 1:max(waking,down),
                      brace:a.action == .hold ? 1:0,
                      tension:a.action == .drag ? 0.74+0.19*sin(a.phase):lettingGo,
                      extensionPhase:a.action == .run ? 1:0,
                      recoil:a.action == .release ? sin(.pi*a.u):0, taps:tap.paws,
                      anticipation:tap.wind, impact:tap.hit)
    }
    private static func ease(_ x:Double) -> Double {
        let t = min(1,max(0,x))
        return t*t*(3-2*t)
    }
}

enum Gait: String, CaseIterable {
    case gallop, bound, trot, amble, scurry, canter
    // Forefoot delay, lateral separation, contact fraction, reach, lift.
    private var timing:(front:Double, stagger:Double, stance:Double, reach:Double, height:Double) {
        switch self {
        case .gallop: return (0.48,0.095,0.255,12.5,12)
        case .bound:  return (0.48,0.028,0.24,11.5,13)
        case .trot:   return (0.50,0.50,0.39,10.5,9)
        case .amble:  return (0.37,0.50,0.54,8.2,5.2)
        case .scurry: return (0.47,0.50,0.43,8.0,7)
        case .canter: return (0.37,0.14,0.28,12,11)
        }
    }
    var suspension:Double {
        switch self {
        case .bound: return 1.25
        case .gallop,.canter: return 1
        case .scurry,.trot: return 0.36
        case .amble: return 0.08
        }
    }

    struct Step {
        var z:Double
        var y:Double
        var toe:Double
        var lateral = 0.0
    }
    func foot(_ travel:Travel,_ front:Bool,_ side:Double) -> Step {
        func trace(_ offset:Double,_ stance:Double,_ reach:Double,_ height:Double) -> Step {
            let x = travel.cycle-offset
            let t = x-floor(x)
            // The paw sweeps back at constant ground speed, then lifts and
            // matches that same velocity at either end of the recovery arc.
            if t<stance { return Step(z:reach*(1-2*t/stance),y:0,toe:0) }
            let q = (t-stance)/(1-stance)
            let slope = -2*(1-stance)/stance
            let swing = q*q*(3-2*q)
            let z = 2*swing-1+slope*q*(1-q)*(1-2*q)
            let dig = sin(Double.pi*q)
            let lift = pow(max(0,dig),1.45)*(1+0.32*cos(Double.pi*q))
            return Step(z:reach*z,y:height*lift,toe:dig*sin(2*Double.pi*q))
        }
        let sideOffset = side>0 ? 0.5:0
        let g = timing
        if travel.groundCycle>0 {
            // Interpolate the timing before evaluating the curve. Blending
            // independent traces would slide one planted foot into midair.
            let fast = travel.fast
            let offset = (front ? 0.24+(g.front-0.24)*fast:0)
                + sideOffset*(1+(2*g.stagger-1)*fast)
            let stance = 0.59+(g.stance-0.59)*fast
            let height = (7.4+(g.height-7.4)*fast)*travel.weight
            let reach = travel.groundCycle*stance/2
            var step = trace(offset,stance,reach,height)
            step.lateral = step.z*travel.crossStep
            step.z *= sqrt(1-travel.crossStep*travel.crossStep)
            step.toe *= travel.weight
            return step
        }
        let walk = trace((front ? 0.24:0)+sideOffset,0.62,7.5,5.8)
        let run = trace((front ? g.front:0)+(side>0 ? g.stagger:0),g.stance,g.reach,g.height)
        func mix(_ a:Double,_ b:Double) -> Double { (a+(b-a)*travel.fast)*travel.weight }
        // Add lift only in the interval with no supporting paws.
        let airStart = g.stance+g.stagger
        let window = max(0.001,g.front-airStart)
        let airborne = max(0,min(1,(travel.cycle-airStart)/window))
        let rise = airborne > 0 && airborne < 1 && window > 0.05 ? pow(sin(.pi*airborne),2)*2.2*suspension : 0
        return Step(z:mix(walk.z,run.z),y:mix(walk.y,run.y+rise),toe:mix(walk.toe,run.toe))
    }
}

// A common impulse travels through the pelvis, spine, neck and extremities.
// Distinct timing at each attachment prevents rigid, simultaneous movement.
struct Gesture {
    let stretch,hold,pull,release,fall,rest,look,breath:Double
    let spin, sway, nod, listen, wave, skip, brace, kick:Double
    init(_ a:Pose,_ t:Travel) {
        func smooth(_ u:Double)->Double { let q = min(1,max(0,u)); return q*q*(3-2*q) }
        func beat(_ low:Double,_ high:Double)->Double {
            let x = smooth((a.u-low)/(high-low))
            return pow(sin(x*Double.pi),2)
        }
        stretch = a.action == .stretch ? smooth(a.u/0.32)*(1-smooth((a.u-0.64)/0.36)):0
        hold = t.brace*(0.92+0.08*sin(5*a.time))
        pull = t.tension
        release = (a.action == .release ? beat(0.02,0.72):0)+0.25*t.recoil
        let k = Topple(a.action == .dizzy ? a.u:0)
        fall = k.fall
        let joyful = a.action == .gentle
        skip = joyful ? beat(0.14,0.66)+0.46*beat(0.56,0.9):0
        brace = joyful ? beat(0.01,0.22)+beat(0.46,0.67)+0.6*beat(0.81,1):0
        kick = fall*sin(11*Double.pi*a.u)
        spin = k.turn+(joyful ? 2*Double.pi*smooth((a.u-0.15)/0.69):0)
        sway = a.action == .gentle ? sin(a.phase*2.5)*a.pulse:0
        listen = a.action == .loading ? sin(a.phase):0
        nod = a.action == .volume ? (0.35+0.65*(a.outputLevel ?? 1))*a.pulse*(0.68-0.32*cos(2.5*a.phase)):0
        let salute = smooth(a.u/0.38)*(1-smooth((a.u-0.51)/0.49))
        let greeting = a.action == .wake ? 0.74*beat(0.25,0.96):0
        wave = a.action == .both ? salute : a.action == .right ? 0.85*salute : greeting
        rest = max(t.rest,t.asleep)
        look = 0.13*hold+0.17*stretch+0.1*release-0.08*pull+0.19*nod+0.13*wave
        breath = sin(3.2*a.time)
    }
}

// Two turns about the spine decelerate into a side fall. The shoulder
// lands before the head, with a small rebound and a slower push back up.
struct Topple {
    let turn, fall, stars, landing:Double
    init(_ u:Double) {
        func ease(_ a:Double,_ b:Double)->Double {
            let k = max(0,min(1,(u-a)/(b-a)))
            return k*k*(3-2*k)
        }
        let spin = ease(0.025,0.55)
        turn = 4*Double.pi*(1-(1-spin)*(1-spin))-0.13*ease(0,0.035)*(1-ease(0.035,0.12))
        let down = ease(0.43,0.605), up = ease(0.807,1)
        landing = down*(1-ease(0.61,0.673))
        fall = down-up-0.09*ease(0.61,0.667)*(1-ease(0.667,0.73))
        stars = ease(0.43,0.577)*(1-ease(0.835,0.974))
    }
}

// Integrate wheel velocity without quantizing incoming events to whole rolls.
// Only choose a landing after the input has gone quiet. New input takes over
// at the current angle and velocity, including halfway through a landing.
struct RollClock {
    private var last = 0.0, until = 0.0, turns = 0.0
    private var rate = 0.0, direction = 1.0, boost = 0.0
    private var landing: (origin:Double, speed:Double, end:Double, duration:Double)?
    private(set) var active = false
    var phase:Double { turns-floor(turns) }
    private var began = 0.0, loweredAt = 0.0
    private var displacement = 0.0
    // Stay close to the hotspot. Travel once across the floor, then
    // continue rolling in place until the wheel changes direction.
    var slide:Double { 15*displacement*low }
    var low:Double {
        guard active else { return 0 }
        let left = landing.map { until+$0.duration-last } ?? 1
        let x = min(1,max(0,min(last-loweredAt,left)/0.12))
        return x*x*(3-2*x)
    }

    mutating func push(_ delta:Double,at now:Double) {
        advance(now)
        let sign = delta > 0 ? 1.0:-1.0
        if !active {
            displacement = 0
            began = now
            loweredAt = now
            turns = 0
            rate = sign*1.35
        } else if let stop = landing {
            // Pick up at the current height if another wheel packet
            // arrives while the pal is getting back on its feet.
            loweredAt = now-min(0.12,until+stop.duration-now)
        }
        if direction != sign { boost = 0 }
        direction = sign
        boost = min(1.35,boost+abs(delta)/96)
        active = true
        landing = nil
        last = now
        until = max(now+0.115,began+0.125)
    }
    mutating func advance(_ now:Double) {
        guard active, now>last else { return }
        while last<min(now,until) {
            let dt = min(1.0/120,min(now,until)-last)
            let speed = direction*(1.35+boost)
            let old = rate
            rate += (speed-rate)*(1-exp(-dt/0.039))
            // Lower the shoulders and lift the chin before pushing off.
            let push = min(1,max(0,(last+dt*0.5-began-0.065)/0.055))
            let delta = dt*(old+rate)*0.5*push*push*(3-2*push)
            turns += delta
            displacement = max(-1,min(1,displacement+delta*1.85))
            boost *= exp(-dt/0.115)
            last += dt
        }
        guard now>=until else { return }
        if landing == nil {
            let end = direction>0 ? ceil(turns):floor(turns)
            let gap = abs(end-turns)
            let duration = max(0.12,min(0.48,1.55*gap/max(1,abs(rate))))
            let speed = direction*min(abs(rate),2.8*gap/duration)
            landing = (turns,speed,end,duration)
        }
        guard let stop = landing else { return }
        last = now
        let elapsed = now-until
        if elapsed>=stop.duration {
            turns = stop.end
            rate = 0
            active = false
            return
        }
        let u = elapsed/stop.duration
        let gap = stop.end-stop.origin
        let previous = turns
        turns = stop.origin+gap*u*u*(3-2*u)+stop.speed*stop.duration*u*(1-u)*(1-u)
        displacement = max(-1,min(1,displacement+(turns-previous)*1.85))
        rate = 6*gap*u*(1-u)/stop.duration+stop.speed*(1-u)*(1-3*u)
    }
}

// The spine points slightly toward the viewer. Rolling around its length
// keeps the screen-space motion lateral, independent of pointer heading.
struct FloorRoll {
    static let heading = 0.52
    let angle, tuck, drift, squash:Double
    let axis:Double
    init(_ a:Pose) {
        if a.action == .dizzy {
            let k = Topple(a.u)
            axis = -0.26
            angle = 1.44*k.fall
            tuck = 0.64*k.fall
            drift = 6*k.fall
            squash = 0.105*k.landing+0.026*k.fall
            return
        }
        axis = -Self.heading
        let w = a.action == .scroll ? a.phase:0
        let envelope = 0.5-0.5*cos(w)
        angle = w
        tuck = 1-pow(1-envelope,3)
        drift = 0
        squash = 0.035*pow(sin(w),4)+0.038*envelope
    }
}
