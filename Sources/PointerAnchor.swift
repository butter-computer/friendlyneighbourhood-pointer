import AppKit

// Positions are in drawing units, with y pointing down. The contact point is
// determined by the display, anatomy and locomotion, never by a hover or tap.
struct PointerAnchor {
    let center:CGPoint
    let x,y,tilt,restAngle:Double
    private let paw:Double
    init(_ point:CGPoint,_ screen:CGRect,_ scale:Double,pal:Pal,movement:Double = 0,pose:Pose? = nil) {
        func ease(_ v:Double)->Double { let u = max(0,min(1,v)); return u*u*(3-2*u) }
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
        if pocket {
            x = side*home.0+rotation-side*1.4*stride
            if pal.id == "dex-092" {
                // Leave space for a short tongue under the orb when viewed
                // from the front or back, even while carrying a document.
                y = home.1 + 8*(1-dx*dx) + 4*max(0,-dz) - 1.5*stride
            } else {
                y = home.1-1.5*stride
            }
        } else {
            x = side*(home.0-3.2*stride) + rotation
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
    private var previous:CGPoint?
    private var last = 0.0
    private var cycle = 0.0
    private var pace = 0.0
    private var travel = 0.0
    private var effort = 0.0
    private var run = 0.0
    private var crossStep = 0.0

    mutating func apply(_ pose:inout Pose,_ anchor:PointerAnchor,scale:Double,pal:Pal) {
        let dt = pose.time-last
        defer { previous = anchor.center; last = pose.time }
        guard var tr = pose.travel else { return }
        guard let previous, dt>0, dt<0.16 else {
            cycle = tr.cycle; pace = 0; run = 0; travel = 0; effort = 0; crossStep = 0
            return
        }
        let walking = pose.action == .walk || pose.action == .run || pose.action == .drag
        let dx = (anchor.center.x-previous.x)/scale
        let dy = (previous.y-anchor.center.y)/scale
        // The camera compresses the floor's depth axis. Avoid advancing a
        // full stride when an in-place turn swings the body around its paw.
        let side = cos(anchor.tilt)*dx+sin(anchor.tilt)*dy
        let depth = cos(anchor.tilt)*dy-sin(anchor.tilt)*dx
        let advance = hypot(side,depth/0.30)
        let plane = walking ? hypot(dx,dy):0
        // Measure the travel gate in screen points so a tiny vertical
        // correction cannot become a full stride when unprojected.
        travel = min(18,travel*exp(-6*dt)+plane*scale)
        let intent = min(1,max(0,(travel-2.5)/4.5))
        let distance = walking ? plane+(advance-plane)*intent:0
        // The head leads a turn. Let the paws take a small lateral step
        // along the true floor path without twisting the face or the spine.
        if distance>0.001 {
            let cross = (side*pose.dy-depth/0.30*pose.dx)/advance
            crossStep += (max(-0.43,min(0.43,cross))*intent-crossStep)*(1-exp(-dt*16))
        }
        tr.crossStep = crossStep
        let speed = min(750,distance/dt)
        pace += (speed-pace)*(1-exp(-dt*17))
        // Require sustained movement before taking full steps. Four-point
        // corrections stay quiet even when the chosen pal is very small.
        let drive = min(1,pace/70)*intent
        effort += (drive-effort)*(1-exp(-dt*(drive>effort ? 24:20)))
        tr.weight = max(tr.weight,effort)
        let compact = pal.id == "biscuit" || pal.id == "puddle"
        let short = ["dex-133","shiba-1","otter-1"].contains(pal.id)
        let span:Double = compact ? 26 : short ? 28:32
        let sprint:Double = compact ? 54 : short ? 68:84
        let blend = min(1,max(0,(pace-78)/(compact ? 95:135)))
        run += (blend*intent-run)*(1-exp(-dt*19))
        // Build up stride length before increasing cadence. At flick speeds
        // use a readable bound instead of spinning feet faster than the eye.
        let stride = (span+(sprint-span)*run)*min(1,tr.weight*1.55)
        let delta = min(distance/max(0.12*span,stride),dt*(3.7+0.75*run))
        cycle = (cycle+delta).truncatingRemainder(dividingBy:1)
        tr.cycle = cycle
        tr.groundCycle = stride
        if compact && pose.action == .walk && run>0.66 { pose.action = .run }
        tr.fast = run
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
