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
