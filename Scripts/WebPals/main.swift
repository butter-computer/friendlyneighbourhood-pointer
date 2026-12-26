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

let webPals = catalog
let headliners = ["soot","puddle","dex-092","dex-133"]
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
let proof = CommandLine.arguments.contains("--proof")
let panels = ["Drag","Type","Roll","Nap","Hearts","Wave"]
func demo(_ pal:Pal,_ row:Int,_ u:Double) -> Pose {
    switch row {
    case 0:
        var a = Pose.sample(.drag,u,angle:0.64)
        a.carry = Carry(kind:.toy,lift:1,sway:0,beat:0,side:1,rotation:a.phase)
        let anchor = PointerAnchor(.init(x:500,y:500),CGRect(x:0,y:0,width:1000,height:1000),1,pal:pal,pose:a,balanced:true)
        a.reach = Reach(x:anchor.x,y:anchor.y,amount:1,facing:1)
        return a
    case 1:
        var keys = KeyBeats()
        keys.strike(0)
        if u>=0.5 { keys.strike(0.22) }
        return keys.pose(u*0.44,pal,1,clock:0.5+0.12*sin(2 * .pi*u))
    case 2: return .sample(.scroll,u,angle:FloorRoll.heading)
    case 3: return .sample(.sleep,u,angle:0.45)
    case 4:
        var a = Pose.sample(.idle,u,angle:0.36)
        a.love = u
        return a
    default: return .sample(.both,u,angle:0.28)
    }
}
if proof {
    func caption(_ text:String,_ x:Int,_ y:Int,_ size:Double) {
        let attrs:[NSAttributedString.Key:Any] = [.font:NSFont.systemFont(ofSize:size,weight:.semibold),.foregroundColor:NSColor(calibratedRed:0.15,green:0.13,blue:0.18,alpha:1)]
        let label = NSAttributedString(string:text,attributes:attrs)
        label.draw(at:.init(x:Double(x)-label.size().width/2,y:Double(y)))
    }
    for mode in ["Pets","Rolls","Toys"] {
        let n = mode=="Rolls" ? 9:mode=="Toys" ? 3:6
        let side = mode=="Toys" ? 304:142
        let rows = mode=="Toys" ? 3:webPals.count
        let image = bitmap((mode=="Toys" ? 0:140)+side*n,rows*side+(mode=="Toys" ? 0:57)) { p in
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext:p.c,flipped:true)
            defer { NSGraphicsContext.restoreGraphicsState() }
            p.c.setFillColor(p.color("FFFCF5"))
            p.c.fill(CGRect(x:0,y:0,width:2000,height:2000))
            for col in 0..<n where mode != "Toys" {
                caption(mode=="Rolls" ? "\(col*45)°":panels[col],140+side*col+side/2,20,20)
            }
            for (i,pal) in webPals.enumerated() {
                if mode=="Toys" {
                    let x=i%3*side,y=i/3*side
                    draw(pal,p,demo(pal,0,0),x,y-12,side,126)
                    caption(pal.name,x+side/2,y+256,22)
                    continue
                }
                caption(pal.name,74,57+side*i+side/2-10,19)
                for col in 0..<n {
                    let row = mode=="Rolls" ? 2:col
                    let u = mode=="Rolls" ? Double(col)/8:[0.0,0.16,0.20,0.26,0.45,0.40][col]
                    draw(pal,p,demo(pal,row,u),140+side*col,57+side*i,side,136)
                }
            }
        }
        writePNG(image,out+"/"+mode+".png")
    }
    exit(0)
}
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
        a.carry = Carry(kind: yarn ? .toy : .file, lift: 1,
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
    members.append(["id":pal.id,"name":pal.name,"toy":pal.toy.label,"paws":paws])
    if !perchesOnly {
        writePNG(bitmap(112,112) { p in p.group(56,56,0,4.3,4.3) { pal.toy.draw(p) } },out+"/"+pal.id+"-toy.png")
        sheet(pal,"demo",180,16,panels.count*2) { x,y in
            let row = y/2
            let phase = Double(y%2*16+x)/32
            return (demo(pal,row,phase),row==4 ? 152:126)
        }
    }
    // Each pal demonstrates a different interaction above the wordmark.
    // Sample a whole number of cycles so the last stride flows into the first.
    if headliners.contains(pal.id) {
        func perch(_ u: Double) -> (Pose,Double) {
            switch pal.id {
            case "soot":
                let t = u*3
                var keys = KeyBeats()
                for strike in [0.03,0.25,0.46,0.68,1.03,1.22,1.83,2.05,2.27,2.5] where strike<=t {
                    keys.strike(strike)
                }
                return (keys.pose(t,pal,1,clock:1.65-1.5*cos(2 * .pi*u)),114)
            case "puddle":
                return (grip(4,u,true),114)
            case "dex-092":
                // One uninterrupted rotation with a soft change of speed
                // across the seam. Keep the first and last velocities equal.
                let turn = u - 0.46*sin(2 * .pi*u)/(2 * .pi)
                return (.sample(.scroll,turn,angle:FloorRoll.heading),136)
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
        sheet(pal, "perch", 256, 8, 8) { x, y in
            perch(Double(y*8+x)/64)
        }
        // Check the virtual endpoint, without storing a duplicate frame.
        func endpoint(_ u:Double) -> Data {
            let (sample,extent) = perch(u)
            return bitmap(256,256) { draw(pal,$0,sample,0,0,256,extent) }.dataProvider!.data! as Data
        }
        let start = endpoint(0), end = endpoint(1)
        let error = zip(start,end).reduce(0) { $0 + abs(Int($1.0)-Int($1.1)) }
        print("Loop seam",pal.name,error)
        precondition(error < 256*4, "Wordmark loop jumps for "+pal.name)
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
    // Eight depths blend into a low, three-quarter side roll. The
    // unmirrored axis is shared by both signs of wheel input.
    sheet(pal,"roll",124,32,16) { x,y in
        let u = Double((y%2)*32+x)/64
        var a = Pose.sample(.scroll,u,angle:FloorRoll.heading)
        var travel = Travel.preview(a)
        travel.rest *= Double(y/2)/7
        a.travel = travel
        return (a,144)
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
