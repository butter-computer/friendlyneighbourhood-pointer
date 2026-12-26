import AppKit

// Render with the shipping rigs. The browser mirrors the 0...pi views.
// Each sheet stays within a 4096px GPU texture, even on mobile.
let out = CommandLine.arguments[1]
func draw(_ pal: Pal, _ pen: Pen, _ pose: Pose, _ x: Int, _ y: Int, _ side: Int, _ extent: Double) {
    let k = Double(side) / extent
    pen.group(Double(x) + Double(side)/2, Double(y) + Double(side)/2, 0, k, k) {
        pal.draw(pen, pose)
        PointerTap.drawSpark(pen,pose,1,false)
    }
}

func sheet(_ pal: Pal, _ suffix: String, _ side: Int, _ columns: Int, _ rows: Int,
           _ pose: (Int, Int) -> (Pose, Double)) {
    autoreleasepool {
        writePNG(bitmap(side * columns, side * rows) { pen in
            for y in 0..<rows {
                for x in 0..<columns {
                    let (sample, extent) = pose(x, y)
                    draw(pal, pen, sample, x * side, y * side, side, extent)
                }
            }
        }, out + "/" + pal.id + "-" + suffix + ".png")
    }
}

let webPals = ["soot","dex-133","dex-092","puddle"].map { id in
    guard let pal = catalog.first(where: { $0.id == id }) else { fatalError("Missing web pal " + id) }
    return pal
}
let perchesOnly = CommandLine.arguments.contains("--perches-only")
if !perchesOnly {
    writePNG(bitmap(144*webPals.count,144) { pen in
        for (i,pal) in webPals.enumerated() {
            draw(pal,pen,.sample(.idle,0.22,angle:0.34),i*144,0,144,103)
        }
    },out+"/picker.png")
}

// Static gesture timelines match Action.duration. The browser chooses the
// frame from elapsed time, independently of the display refresh rate.
let reactions: [(Action, Int)] = [(.idle,3), (.sit,2), (.lieDown,2), (.sleep,2), (.stretch,2),
                                  (.idle,3), (.gentle,2), (.dizzy,3)]
var members = [[String: Any]]()
for pal in webPals {
    let screen = CGRect(x:0,y:0,width:1000,height:1000)
    let point = CGPoint(x:500,y:500)
    func anchor(_ pose: Pose) -> PointerAnchor {
        PointerAnchor(point, screen, 1, pal:pal, pose:pose, balanced:true)
    }
    func contact(_ pose: Pose) -> Reach {
        let a = anchor(pose)
        let score = PointerTap.score(pal,pose,a.contact(point,scale:1,amount:1))
        return Reach(x:a.x,y:a.y,amount:1,facing:score < 0 ? -1:1)
    }
    func grip(_ row: Int, _ phase: Double, _ yarn: Bool) -> Pose {
        var a = Pose.sample(.drag,phase,angle:Double(row) * .pi/12)
        let side = contact(a).side
        // The first half of each drag row carries a file with the free paw.
        // The second half uses the two-paw yarn grip from the desktop app.
        let beat = sin(phase * 2 * .pi)
        a.carry = Carry(kind: yarn ? .yarn : .file, lift: 1,
                        sway: yarn ? 0 : 0.07 * beat, beat: yarn ? 0 : 1.3 * beat,
                        side: side, rotation: phase * 2 * .pi)
        let goal = anchor(a)
        a.reach = Reach(x:goal.x,y:goal.y,amount:1,facing:side)
        return a
    }
    let paws = (0...12).map { i in
        let a = grip(i,0,false).reach!, b = grip(i,0,true).reach!
        return [a.x,a.y,b.x,b.y].map { ($0*100).rounded()/100 }
    }
    members.append(["id":pal.id,"name":pal.name,"paws":paws])
    // Each pal demonstrates a different interaction above the wordmark.
    // Sample a whole number of cycles so the last stride flows into the first.
    sheet(pal, "perch", 256, 8, 8) { x, y in
        let u = Double(y*8+x)/64
        switch pal.id {
        case "soot":
            let t = u*3
            var keys = KeyBeats()
            for strike in [0.03,0.25,0.46,0.68,1.03,1.22,1.83,2.05,2.27,2.5] where strike<=t {
                keys.strike(strike)
            }
            return (keys.pose(t,pal,1),114)
        case "puddle":
            return (grip(4,u,true),114)
        case "dex-092":
            let t = min(1,max(0,(u-0.09)/0.82))
            return (.sample(.scroll,t*t*(3-2*t),angle:0.51),114)
        case "dex-133":
            // Integrate speed over the loop instead of resetting phase when
            // the gait changes. Four steps, with the sprint in the middle.
            let phase = 2 * Double.pi * u
            let stride = 4*u - 1.5*sin(phase)/(2 * .pi)
            let blend = (1-cos(phase))*0.5
            var a = Pose.sample(.walk,u,angle:0.90)
            a.travel = Travel(cycle:stride.truncatingRemainder(dividingBy:1),
                              weight:1,fast:blend,extensionPhase:blend)
            return (a,136)
        default: fatalError("Missing wordmark animation for " + pal.id)
        }
    }
    if perchesOnly { continue }
    sheet(pal, "walk", 120, 32, 20) { x, y in
        if y == 19 { return (.sample(.idle,0.22,angle:Double(min(x,18)) * .pi/18),132) }
        return (.sample(.walk,Double(x)/32,angle:Double(y) * .pi/18),132)
    }
    sheet(pal, "run", 120, 32, 19) { x, y in
        return (.sample(.run,Double(x)/32,angle:Double(y) * .pi/18),152)
    }
    // Sample the live app's stroke integrator at 60 Hz. The first four
    // frames differ when the paw is already out over a clickable control.
    func tap(_ action:Action,_ view:Int,_ frame:Int,extended:Bool = false) -> Pose {
        let angle = Double(view) * .pi/12
        let dt = 1.0/60
        var travel = Travel()
        var phase = extended ? 1.0:0.0
        var amount = phase
        for i in 0...frame {
            travel.advance(dt:dt,speed:0,turn:0,moving:false,active:action,
                           progress:Double(i)*dt/action.duration)
            if i>0 {
                amount = PointerTap.advance(&phase,dt:dt,action:action,tapping:true,reaching:true)
            }
        }
        var a = Pose.sample(action,Double(frame)*dt/action.duration,angle:angle)
        a.travel = travel
        let target = contact(a)
        a.plantedSide = target.side
        a.reach = Reach(x:target.x,y:target.y,amount:amount,facing:target.side)
        return a
    }
    sheet(pal, "tap", 124, 32, 26) { x,y in
        let view = y%13
        if x < 28 {
            return (tap(y<13 ? .left:.right,view,x%24,extended:x>=24),144)
        }
        // Eight neutral reach poses, split across the two banks.
        let phase = Double(x-28+(y<13 ? 0:4))/7
        var a = Pose.sample(.idle,0.14,angle:Double(view) * .pi/12)
        let target = contact(a)
        a.reach = Reach(x:target.x,y:target.y,amount:phase*phase*(3-2*phase),facing:target.side)
        return (a,144)
    }
    sheet(pal, "grip", 124, 32, 26) { x, y in
        if y >= 13 { return (grip(y-13,Double(x%16)/16,x>=16),144) }
        if x < 30 { return (tap(.both,y,x),144) }
        return (tap(.hold,y,x==30 ? 3:16,extended:true),144)
    }
    // Two rows per heading. Preserve the direction of travel across the roll.
    sheet(pal,"roll",124,32,26) { x,y in
        let u = Double((y%2)*32+x)/64
        return (.sample(.scroll,u,angle:Double(y/2) * .pi/12),144)
    }
    sheet(pal, "rest", 164, 16, 19) { x, y in
        var start = 0
        for (i,slot) in reactions.enumerated() {
            if y < start+slot.1 {
                let u = Double((y-start)*16+x)/Double(slot.1*16)
                var a = Pose.sample(slot.0,u,angle:0.52)
                if i == 5 { a.love = u }
                return (a, i == 5 || i == 7 ? 164:136)
            }
            start += slot.1
        }
        fatalError("Missing timeline")
    }
}
if !perchesOnly {
    try JSONSerialization.data(withJSONObject:members,options:[.sortedKeys])
        .write(to:URL(fileURLWithPath:out+"/pals.json"))
}
