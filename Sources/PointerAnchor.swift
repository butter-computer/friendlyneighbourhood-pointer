import AppKit

// Positions are in drawing units, with y pointing down. The contact point is
// determined by the display, anatomy and locomotion, never by a hover or tap.
struct PointerAnchor {
    var center:CGPoint
    let tracked:CGPoint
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
        if let ball = pose?.carry, ball.kind == .toy, pal.id != "dex-092" {
            // Keep the contact pad on the cursor. Rotate the shoulder line
            // around that pad as the ball rolls behind the chest.
            let width = pocket ? 0.0:1.8
            let natural = side*home.0+rotation+balance-side*stride*(pocket ? 1.4:3.2)
            let contact = (depth+width)*dx+ball.side*8.25*dz
            let rear = ease(-dz)
            x = natural+(contact-natural)*ball.lift
            // Lower the beach ball below Puddle's beak without changing tap height.
            let ballDrop = pal.id == "puddle" ? 4.0*ball.lift:0
            y = home.1+ballDrop-(pocket ? 1.5:2.4)*stride+(pocket ? 0:3)*(1-abs(side))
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
        let pointer = walking ? hypot(anchor.tracked.x-previous.tracked.x,anchor.tracked.y-previous.tracked.y):0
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
        let intent = min(1,max(0,(travel-2.5)/3.4))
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
        // A slow, continuous stroke on a small pal can stay below the
        // full-stride threshold. Give it a little lift without a full bound.
        let lift = max(intent,0.42*min(1,travel/2.5)*max(0,1-scale)/0.72)
        let drive = min(1,speed/(max(0.60,scale)*62))*lift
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
        let target = max(minimum,rhythm)*min(1,speed/20)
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

// The filtered pointer drives the whole pal on every frame. Use the physical
// point for gestures, paw selection and the exact click position.
struct PointerResponse {
    private var last = 0.0
    private var previous:PointerAnchor?
    private var previousScale=0.0
    private var stage:CGRect = .zero
    private var chosen:Double?
    private var heldSide:Double?
    private var lastPress = -1

    mutating func frame(_ motion:Motion,_ t:Double,_ point:CGPoint,_ shown:CGPoint,_ screen:CGRect,
                        _ pal:Pal,_ scale:Double,_ movement:Double,held:Bool,focus:Bool,
                        item:DragKind? = nil,menu:Bool = false) -> (Pose,PointerAnchor) {
        if stage != screen || t-last>0.2 {
            self = PointerResponse()
            stage = screen
        }
        if [Action.left,.right,.both].contains(motion.action) && lastPress != motion.serial {
            lastPress=motion.serial
            heldSide=nil
        }
        let rest = PointerAnchor(shown,screen,scale,pal:pal).restAngle
        var a = motion.frame(t,point,held:held,restAngle:rest,focus:focus,item:item,scale:scale)
        if let locked=heldSide { a.carry?.side=locked }
        var anchor = PointerAnchor(shown,screen,scale,pal:pal,movement:movement,pose:a,balanced:true)
        // As the shoulders rotate, the preferred contact moves from one
        // side of the body to the other. Spend only part of each pointer
        // displacement on that adjustment. Never drift after input stops.
        if let previous, previousScale==scale, !menu, anchor.tilt==0, previous.tilt==0,
           a.carry == nil, [.idle,.walk,.run,.left,.right,.both,.hold].contains(a.action) {
            let dx=shown.x-previous.tracked.x, dy=shown.y-previous.tracked.y
            let x=previous.center.x+dx, y=previous.center.y+dy
            let cx=anchor.center.x-x, cy=anchor.center.y-y
            let correction=min(1,0.52*hypot(dx,dy)/max(0.0001,hypot(cx,cy)))
            anchor.center=CGPoint(x:x+cx*correction,y:y+cy*correction)
        }
        last=t
        previousScale=scale
        previous=anchor
        let target=anchor.contact(point,scale:scale,amount:1)
        let planting = [Action.left,.right,.both,.hold,.drag,.release].contains(a.action) || a.carry != nil
        if !planting { heldSide=nil }
        // Project the two shoulder lines onto the floor. Use a small
        // deadband on hover, then keep the chosen limb through release.
        let score = PointerTap.score(pal,a,target)
        if chosen == nil || abs(score)>1.1 { chosen = score<0 ? -1:1 }
        if planting && heldSide == nil { heldSide = score<0 ? -1:1 }
        anchor.paw = heldSide ?? chosen ?? 1
        a.plantedSide = anchor.paw
        a.carry?.side = anchor.paw
        return (a,anchor)
    }
}

// Shared by the desktop overlay and the browser's animation exporter.
enum PointerTap {
    static func score(_ pal:Pal,_ a:Pose,_ target:Reach) -> Double {
        let compact = ["biscuit","puddle","dex-025"].contains(pal.id)
        let forward = compact ? 8.0:13.0
        let height = compact && pal.id != "biscuit" ? 17.0:27.0
        return (target.x-forward*a.dx)*a.dy - 0.30*(target.y-height-0.30*forward*a.dy)*a.dx
    }

    static func advance(_ phase:inout Double,dt:Double,action:Action,tapping:Bool,reaching:Bool) -> Double {
        let rate = tapping ? 15.0:7.8
        // Retract before the first shoulder touches down. The target is
        // screen-fixed, while paws are already turning into the roll.
        let retract = [.scroll,.dizzy,.gentle].contains(action) ? 14.0:6.6
        phase = min(1,max(0,phase + min(dt,0.05)*(reaching ? rate:-retract)))
        return phase*phase*(3-2*phase)
    }

    // Use the same contact coordinates as the paw or tongue. The glint
    // appears on the plant beat, leaving the central pointer dot clear.
    static func drawSpark(_ p:Pen,_ pose:Pose,_ scale:Double,_ reduceMotion:Bool) {
        guard [.left,.right,.both].contains(pose.action),
              let reach = pose.reach, reach.amount >= 0.98 else { return }
        let progress = (pose.t - pose.action.duration*0.21)/0.19
        guard progress > 0, progress < 1 else { return }
        let fade = min(1,progress*6)*min(1,(1-progress)*1.65)
        let bloom = reduceMotion ? 0.46 : 1-pow(1-progress,3)
        let size = min(1.28,max(0.87,0.65/max(0.01,scale)))
        let direction = atan2(reach.y,reach.x)
        p.group(reach.x,reach.y,direction,size,size) {
            p.alpha(fade) {
                let distance = 8.5+6*bloom
                let radius = reduceMotion ? 3.6:4.3*(1-0.45*progress)
                p.group(distance,0,-direction+0.12) {
                    p.star(0,0,radius+1.0,"B96A17")
                    p.star(0,0,radius,"FFD459")
                }
                for side in [-1.0,1.0] {
                    p.group(0,0,side*0.88) {
                        let ray: [Pt] = [(distance-4,0),(distance-0.5,0)]
                        p.line(ray,"C2741C",2.65)
                        p.line(ray,"FFDA65",1.68)
                    }
                }
            }
        }
    }
}
