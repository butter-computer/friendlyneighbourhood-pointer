import AppKit

// Positions are in drawing units, with y pointing down. The contact point is
// determined by the display, anatomy and locomotion, never by a hover or tap.
struct PointerAnchor {
    var center:CGPoint
    let tracked:CGPoint
    var stepping = false
    let x,y,tilt,restAngle:Double
    var paw:Double
    init(_ point:CGPoint,_ screen:CGRect,_ scale:Double,pal:Pal,movement:Double = 0,pose:Pose? = nil,balanced:Bool = false) {
        func ease(_ v:Double)->Double { let u = max(0,min(1,v)); return u*u*(3-2*u) }
        tracked = point
        let left = (point.x-screen.minX)/scale
        let top = (screen.maxY-point.y)/scale
        let side = 2*ease((left-32)/85)-1
        restAngle = 0.52*side
        paw = pose?.plantedSide ?? restAngle
        let upper = 1-ease((top-4)/88)
        let pocket = pal.id == "biscuit" || pal.id == "puddle" || pal.id == "dex-092"
        // Bank underneath the menu bar as a unit. The local target must
        // stay below the shoulders, even at the left-side crossover.
        let right = (screen.maxX-point.x)/scale
        tilt = (2.64+0.50*ease((80-right)/70))*upper
        // A hand sits higher than a walking paw. Keep the tongue just outside
        // the mist. Bring the stride a few drawing units closer during travel.
        let home:Pt
        switch pal.id {
        case "dex-025": home = (21,17)
        case "biscuit": home = (15,32)
        case "puddle": home = (20,18)
        case "dex-092": home = (27,17)
        default: home = (23,32)
        }
        let stride = movement*(1-upper)
        // Rotate the resting contact with the same heading as the body.
        // Use continuous sine and cosine across profile and rear views, so
        // the nearest paw never switches abruptly when crossing a quadrant.
        let dx = pose?.dx ?? sin(restAngle), dz = pose?.dy ?? cos(restAngle)
        let depth:Double
        switch pal.id {
        case "dex-092": depth = 27
        case "puddle": depth = 4
        case "biscuit": depth = 12
        case "dex-025": depth = 12
        default: depth = 18
        }
        let lateral = (home.0-depth*sin(0.52))/cos(0.52)
        let rotation = depth*(dx-sin(restAngle))+side*lateral*(dz-cos(restAngle))
        let balance = balanced && pal.id != "dex-092" ? side*(6.5-lateral)*dz:0
        if let ball = pose?.carry, ball.kind == .yarn, pal.id != "dex-092" {
            // Keep the contact pad on the cursor. Rotate the shoulder line
            // around that pad as the ball rolls behind the chest.
            let width = pocket ? 0.0:1.8
            let natural = side*home.0+rotation+balance-side*stride*(pocket ? 1.4:3.2)
            let contact = (depth+width)*dx+ball.side*8.25*dz
            let rear = ease(-dz)
            x = natural+(contact-natural)*ball.lift
            y = home.1-(pocket ? 1.5:2.4)*stride+(pocket ? 0:3)*(1-abs(side))
                - ball.lift*(2.475*ball.side*dx+rear*(pocket ? 8:12))
        } else if pocket {
            x = side*home.0+rotation+balance-side*1.4*stride
            if pal.id == "dex-092" {
                // Leave space for a short tongue under the orb when viewed
                // from the front or back, even while carrying a document.
                y = home.1 + 8*(1-dx*dx) + 4*max(0,-dz) - 1.5*stride
            } else {
                y = home.1-1.5*stride
            }
        } else {
            x = side*(home.0-3.2*stride) + rotation+balance
            y = home.1+3*(1-abs(side))-2.4*stride
        }
        let offset = cos(tilt)*x - sin(tilt)*y
        let dy = sin(tilt)*x + cos(tilt)*y
        center = CGPoint(x:point.x-offset*scale,y:point.y+dy*scale)
    }

    // Invert the overlay transform at the unsmoothed, physical click position.
    func contact(_ point:CGPoint,scale:Double,amount:Double)->Reach {
        let dx = (point.x-center.x)/scale, dy = (center.y-point.y)/scale
        return Reach(x:dx*cos(tilt)+dy*sin(tilt),y:dy*cos(tilt)-dx*sin(tilt),amount:amount,
                     facing:paw)
    }
}

// Feed the displayed center back into the stride instead of guessing a
// cadence from mouse velocity. The pointer and its hit test stay untouched.
struct GroundTrack {
    private var previous:PointerAnchor?
    private var speed = 0.0, cadence = 0.0, length = 0.0
    private var sprinting = false
    private var dwell = 0.0
    private var last = 0.0
    private var cycle = 0.0
    private var pace = 0.0
    private var travel = 0.0
    private var effort = 0.0
    private var run = 0.0
    private var crossStep = 0.0

    mutating func apply(_ pose:inout Pose,_ anchor:PointerAnchor,scale:Double,pal:Pal) {
        let dt = pose.time-last
        defer { previous = anchor; last = pose.time }
        guard var tr = pose.travel else { return }
        guard let previous, dt>0, dt<0.16 else {
            self = GroundTrack()
            cycle = tr.cycle
            return
        }
        let walking = pose.action == .walk || pose.action == .run || pose.action == .drag
        // A step across the screen has the same intent in any direction.
        // Ignore motion caused by banking, changing size or turning in place.
        // The pointer can already be still while the first step is landing.
        let strideStep = hypot(anchor.center.x-previous.center.x,anchor.center.y-previous.center.y)
        let input = hypot(anchor.tracked.x-previous.tracked.x,anchor.tracked.y-previous.tracked.y)
        let pointer = walking ? (anchor.stepping ? strideStep:input):0
        let instant = min(560,pointer/dt)
        speed += (instant-speed)*(1-exp(-dt*12))
        // Different thresholds and a short dwell absorb uneven mouse packets.
        // Once committed, complete the transition on the same stride clock.
        let change = sprinting ? speed<145 : speed>230
        dwell = change ? dwell+dt:0
        if dwell >= (sprinting ? 0.095:0.065) {
            sprinting.toggle()
            dwell = 0
        }
        if pose.action == .walk || pose.action == .run {
            pose.action = sprinting ? .run:.walk
        }
        let dx = (anchor.center.x-previous.center.x)/scale
        let dy = (previous.center.y-anchor.center.y)/scale
        // The camera compresses the floor's depth axis. Avoid advancing a
        // full stride when an in-place turn swings the body around its paw.
        let side = cos(anchor.tilt)*dx+sin(anchor.tilt)*dy
        let depth = cos(anchor.tilt)*dy-sin(anchor.tilt)*dx
        let advance = hypot(side,depth/0.30)
        let plane = walking ? hypot(dx,dy):0
        // Measure the travel gate in screen points so a tiny vertical
        // correction cannot become a full stride when unprojected.
        travel = min(18,travel*exp(-6*dt)+pointer)
        let intent = anchor.stepping ? 1:min(1,max(0,(travel-2.5)/3.4))
        let distance = walking ? plane+(advance-plane)*intent:0
        // The head leads a turn. Let the paws take a small lateral step
        // along the true floor path without twisting the face or the spine.
        if distance>0.001 {
            let cross = (side*pose.dy-depth/0.30*pose.dx)/advance
            crossStep += (max(-0.43,min(0.43,cross))*intent-crossStep)*(1-exp(-dt*16))
        }
        tr.crossStep = crossStep
        pace += (min(750,distance/dt)-pace)*(1-exp(-dt*15))
        // Require sustained movement before taking full steps. Four-point
        // corrections stay quiet even when the chosen pal is very small.
        let push = anchor.stepping ? min(0.88,strideStep/(dt*scale*42)):0
        let drive = max(push,min(1,speed/(max(0.60,scale)*62))*intent)
        effort += (drive-effort)*(1-exp(-dt*(drive>effort ? 24:20)))
        tr.weight = max(min(tr.weight,0.28),effort)
        let compact = pal.id == "biscuit" || pal.id == "puddle"
        let short = ["dex-133","shiba-1","otter-1"].contains(pal.id)
        let span:Double = compact ? 26 : short ? 28:32
        let sprint:Double = compact ? 54 : short ? 68:84
        run = min(1,max(0,run + dt*(sprinting ? 4.2:-4.8)))
        let mix = run*run*(3-2*run)
        // Start with short steps, then quicken the walk before breaking
        // into a bound. The camera compresses depth, so depth travel can
        // use a longer stride without throwing paws out to either side.
        let quick = min(1,speed/230)
        let walkHz = 0.96 + 2.23*pow(quick,0.82) + (compact ? 0.12:0)
        let runHz = 3.28 + min(0.88,max(0,speed-230)/340)
        let rhythm = walkHz+(runHz-walkHz)*mix
        let depthShare = min(1,max(0,(pace*scale/max(1,speed)-1)/1.7))
        let reach = span*1.55+(72-span*1.55)*depthShare
        let maximum = reach+(sprint-reach)*mix
        let stride = min(maximum*min(1,tr.weight*1.55),pace/rhythm)
        let limit = 1.3 + 2.1*pow(quick,0.38)
        let minimum = min(limit,pace/max(0.42*span,stride))
        let target = max(2.3*push,max(minimum,rhythm)*min(1,speed/20))
        cadence += ((walking ? target:0)-cadence)*(1-exp(-dt*22))
        cycle = (cycle+dt*cadence).truncatingRemainder(dividingBy:1)
        tr.cycle = cycle
        length += (stride-length)*(1-exp(-dt*(walking ? 16:27)))
        tr.groundCycle = length
        tr.fast = mix
        pose.travel = tr
    }
}

// Keep the panel and dot at their original sizes. A short grace period
// bridges gaps between menu rows and delayed accessibility responses.
struct MenuFit {
    private var last = 0.0, until = -Double.infinity
    private var scale = 1.0
    mutating func update(_ inside:Bool,_ time:Double)->Double {
        let dt = min(0.05,max(0,time-last))
        last = time
        if inside { until = time+0.12 }
        let target = time<until ? 0.76:1.0
        scale += (target-scale)*(1-exp(-dt*(target<1 ? 21:14)))
        if abs(target-scale)<0.001 { scale = target }
        return scale
    }
}

// Desktop gesture state. Use the real pointer for clicks and drag thresholds,
// even while a pal is looking around or turning on the spot.
struct PointerResponse {
    private var last = 0.0
    private var pivot:CGPoint?
    private var previous:CGPoint?
    private var stage:CGRect = .zero
    private var movingUntil = 0.0
    private var offset = SIMD2<Double>.zero
    private var gaze = SIMD2<Double>.zero
    private var chosen:Double?
    private var heldSide:Double?
    private var lastPress = -1
    private var previousCenter:CGPoint?
    private var previousScale=0.0
    private var turn:Turn?
    private var boundary:(point:CGPoint,origin:CGPoint)?
    private var stepStart:Double?

    private struct Turn {
        let origin:CGPoint
        let heading, arc, start:Double
        var progress = 0.0
        var fraction:Double { progress*progress*(3-2*progress) }
        var yaw:Double { heading+arc*fraction }
        var remaining:Double { arc*(1-fraction) }

        mutating func advance(_ point:CGPoint,_ time:Double,_ scale:Double) {
            // A slow pivot takes a fraction of a second. A rapid sweep
            // finishes it over a short distance to keep up with the dot.
            let travel=hypot(point.x-origin.x,point.y-origin.y)
            let byDistance=(travel/scale-16)/14
            let duration=0.055+0.145*abs(arc)/Double.pi
            progress=min(1,max(progress,(time-start)/duration,byDistance))
        }
    }

    mutating func frame(_ motion:Motion,_ t:Double,_ point:CGPoint,_ shown:CGPoint,_ screen:CGRect,
                        _ pal:Pal,_ scale:Double,_ movement:Double,held:Bool,focus:Bool,
                        item:DragKind? = nil,menu:Bool = false,reduce:Bool = false) -> (Pose,PointerAnchor) {
        let dt = max(0.001,min(0.05,t-last))
        if stage != screen || t-last>0.2 {
            self = PointerResponse()
            stage = screen
        }
        defer { last=t; previous=point; previousScale=scale }
        let lastPoint = previous ?? point
        let step = hypot(point.x-lastPoint.x,point.y-lastPoint.y)
        let action = motion.action
        let clicking = [Action.left,.right,.both,.hold].contains(action)
        if [.left,.right,.both].contains(action) && lastPress != motion.serial {
            lastPress=motion.serial
            heldSide=nil
        }
        let free = [.walk,.run,.idle].contains(action)
        let radius = 16*scale
        let home = pivot ?? lastPoint
        var local = SIMD2<Double>(point.x-home.x,point.y-home.y)
        let distance = hypot(local.x,local.y)
        let heading = motion.heading
        let dx = 0.72*local.x, dy = -local.y
        let reversing = dx*sin(heading)+dy*cos(heading) < -0.55*hypot(dx,dy)
        let canTurn = free && !held && !menu && !reduce && item == nil && pal.id != "dex-092"
        if !canTurn {
            if clicking && (turn != nil || stepStart != nil || boundary != nil) && step<=radius {
                movingUntil=t
            }
            boundary=nil
            turn=nil
            stepStart=nil
        }
        // A reversal may start during the last stride. Give the neck the
        // same room it gets at rest, without waiting for the walk to expire.
        let leaving = t>=movingUntil && distance>radius
        if canTurn && (reversing || leaving) && turn == nil {
            stepStart=nil
            boundary=nil
            movingUntil=t
            if distance>radius {
                let delta = atan2(dx,dy)-heading
                var arc = atan2(sin(delta),cos(delta))
                // Prefer a front view for a near-exact sideways about-face.
                if abs(arc)>2.94 && sin(heading)*arc>0 {
                    arc -= 2*Double.pi*(arc>0 ? 1:-1)
                }
                turn=Turn(origin:home,heading:heading,arc:arc,start:t-dt)
            }
        }
        let looking = (free || clicking) && t>=movingUntil && distance<=radius && item == nil && turn == nil && stepStart == nil
        if turn != nil {
            turn?.advance(point,t,scale)
            pivot=point
            local = .zero
            offset = .zero
            movingUntil=t+0.115
        } else if looking {
            pivot=home
            offset = -local
        } else {
            if step>0.05 || !free { movingUntil=t+0.115 }
            pivot=point
            local = .zero
            offset *= exp(-dt*(held ? 44:26))
        }
        let yaw = turn?.yaw ?? (looking && canTurn && reversing ? heading:nil)
        let rest = PointerAnchor(shown,screen,scale,pal:pal).restAngle
        var a = motion.frame(t,point,held:held,restAngle:rest,focus:focus,item:item,scale:scale,looking:looking,turn:yaw)
        if ![.walk,.run,.idle].contains(a.action) && !clicking {
            turn=nil; boundary=nil; stepStart=nil
        }
        // Keep a small exploration inside the neck's range. Fade the
        // gaze into a normal turn as continuous travel resumes.
        let lead=max(-0.86,min(0.86,(turn?.remaining ?? 0)*0.75))
        let eye = SIMD2<Double>(lead+0.91*local.x/radius,-0.31*local.y/radius)
        gaze += (eye-gaze)*(1-exp(-dt*16))
        if let swing=turn {
            // Let the spine catch up to the head without an overshoot.
            let limit=abs(swing.remaining)+0.7*(1-swing.fraction)
            gaze.x=max(-limit,min(limit,gaze.x))
        }
        a.gaze = gaze
        let at = looking ? home:CGPoint(x:shown.x+offset.x,y:shown.y+offset.y)
        if let locked=heldSide { a.carry?.side=locked }
        var anchor = PointerAnchor(at,screen,scale,pal:pal,movement:looking ? 0:movement,pose:a,balanced:true)
        if let swing=turn, let prior=previousCenter {
            // Complete the turn on planted feet. A fresh walk starts
            // even if the input ended during the pivot.
            if swing.progress<1 {
                a.action = .idle
                anchor.center=prior
            } else {
                boundary=(prior,swing.origin)
                let travel=hypot(point.x-swing.origin.x,point.y-swing.origin.y)/scale
                stepStart=travel>48 ? nil:t-dt
                turn=nil
            }
        }
        // Switching the leading paw can move its natural anchor sideways by
        // more than the whole stroke. Keep short steps on the pointer path,
        // widening the corridor as the pointer moves farther away.
        if let edge=boundary {
            let x=point.x-edge.origin.x, y=point.y-edge.origin.y
            let amount=min(1,max(0,(hypot(x,y)/scale-40)/44))
            let natural=anchor.center.x
            let along=edge.point.x+x*0.76
            let slack=abs(x)*0.26+abs(y)*0.08
            let near=max(along-slack,min(along+slack,natural))
            anchor.center.x=near+(natural-near)*amount*amount
            if amount>=1 || abs(natural-near)<0.001 { boundary=nil }
        }
        // Returning to a resting heading must not pull the body around
        // the paw. Still let menu scaling reposition the overlay.
        if looking && !menu && previousScale==scale, let prior=previousCenter { anchor.center=prior }
        if let start=stepStart, let prior=previousCenter {
            let x=anchor.center.x-prior.x, y=anchor.center.y-prior.y
            let gap=hypot(x,y)/scale
            // Accelerate out of the plant and brake for a short destination.
            // Bound the gap on a fast sweep so the cursor stays within reach.
            let age=t-start
            let ramp=min(1,age/0.11)
            let rate=min(110*ramp,sqrt(2*880*gap))
            let remaining=max(0,1-age/0.30)
            let sweep=min(1,max(0,(step/dt-300)/640))
            let budget=28*remaining*remaining*(3-2*remaining)*(1-sweep)
            let stride=min(gap,max(rate*dt,gap-budget))
            if gap>0 {
                anchor.center=CGPoint(x:prior.x+x*stride/gap,y:prior.y+y*stride/gap)
                anchor.stepping=true
                a.action = .walk
            }
            stepStart=stride<gap ? start:nil
        }
        previousCenter=anchor.center
        let target=anchor.contact(point,scale:scale,amount:1)
        let planting = [Action.left,.right,.both,.hold,.drag,.release].contains(a.action) || a.carry != nil
        if !planting { heldSide=nil }
        // Project the two shoulder lines onto the floor. Use a small
        // deadband on hover, then keep the chosen limb through release.
        let compact = ["biscuit","puddle","dex-025"].contains(pal.id)
        let forward = compact ? 8.0:13.0
        let height = compact && pal.id != "biscuit" ? 17.0:27.0
        let score = (target.x-forward*a.dx)*a.dy - 0.30*(target.y-height-0.30*forward*a.dy)*a.dx
        if chosen == nil || abs(score)>1.1 { chosen = score<0 ? -1:1 }
        if planting && heldSide == nil { heldSide = score<0 ? -1:1 }
        anchor.paw = heldSide ?? chosen ?? 1
        a.plantedSide = anchor.paw
        a.carry?.side = anchor.paw
        return (a,anchor)
    }
}
