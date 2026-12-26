import AppKit

struct Pal {
    let id: String
    let name: String
    let family: String
    let stage: Int
    let color: String
    let power: String
    private let customToy: RollingToy?
    private let render: (Pen, Pose) -> Void
    init(id:String,name:String,family:String,stage:Int,color:String,power:String,toy:RollingToy? = nil,draw:@escaping (Pen,Pose)->Void) {
        self.id = id; self.name = name; self.family = family; self.stage = stage
        self.color = color; self.power = power; self.customToy = toy; self.render = draw
    }
    var actions:[Action] { power.isEmpty ? Action.allCases.filter { $0 != .special } : Action.allCases }
    func draw(_ p:Pen,_ pose:Pose) {
        guard power.isEmpty else { render(p,pose); return }
        if pose.effects { pose.typing?.draw(p) }
        var clean = pose
        if pose.action == .special {
            clean = Pose(action:.idle,time:pose.time,t:pose.t,u:pose.u,dx:pose.dx,dy:pose.dy,speed:pose.speed,bones:pose.bones,travel:pose.travel)
        }
        if clean.carry?.kind == .toy { clean.carry?.toy = toy }
        if clean.effects, let reach=clean.reach, clean.carry?.kind == .toy, id != "dex-092" {
            clean.carry?.holdBall(at:reach,dx:clean.dx,dz:clean.dy)
            // The body itself masks the yarn on the back half of a turn.
            clean.carry?.ball(p)
        }
        clean.effects = false
        if clean.rollOffset != 0 {
            p.group(clean.rollOffset,0) { render(p,clean) }
        } else { render(p,clean) }
        if pose.effects {
            pose.drawReaction(p)
            if let u = pose.love { CircleLove.draw(p,u) }
        }
    }
}

enum Action: String, CaseIterable {
    case idle, walk, run, stretch, left, right, both, hold, drag, release, scroll, loading, gentle, dizzy, volume, special, sit, lieDown, sleep, wake
    var duration: Double {
        switch self {
        case .walk,.wake: return 0.62
        case .run: return 0.38
        case .scroll: return 0.58
        case .loading: return 1.2
        case .idle,.sit,.sleep: return 3
        case .hold: return 1.15
        case .drag: return 0.72
        case .release: return 0.46
        case .lieDown: return 1.6
        case .stretch: return 1.42
        case .left,.right: return 0.4
        case .both: return 0.5
        case .volume: return 0.8
        case .gentle: return 1.3
        case .dizzy: return 1.9
        case .special: return 1.8
        }
    }
    var loops: Bool { [.walk,.run,.scroll,.loading,.idle,.sit,.sleep,.drag,.hold].contains(self) }
    var label: String {
        switch self {
        case .hold: return "Long press"
        case .lieDown: return "Lie down"
        case .scroll: return "Roll"
        case .left: return "Left click"
        case .right: return "Right click"
        case .both: return "Middle click"
        case .gentle: return "Soft shake"
        case .dizzy: return "Hard shake"
        default: return rawValue.capitalized
        }
    }
}

struct Pose {
    var action: Action
    let time, t, u, dx, dy, speed: Double
    // Local coordinates of the actual pointer in the rendered pose.
    var rollOffset = 0.0
    var typing:TypingPaws?
    var reach:Reach?
    var plantedSide:Double?
    var carry:Carry?
    var gaze = SIMD2<Double>.zero
    var push = SIMD2<Double>.zero
    var love:Double?
    var outputLevel:Double?
    var volumePhase:Double?
    var delight:Double {
        guard let u = love else { return 0 }
        return min(1, min(u*8,(1-u)*6))
    }
    var effects = true
    var bones = false
    var travel: Travel? = nil
    var phase: Double { u * 2 * Double.pi }
    var pulse: Double { sin(.pi*u) }
    static func sample(_ action:Action, _ u:Double = 0.22, angle:Double = 0.24) -> Pose {
        let t = u*action.duration
        // The web atlas wraps after one cycle. Only the live app has
        // an independent, continuous breathing and ear-flick clock.
        let periodic = action == .scroll || action == .walk || action == .run || action == .drag
        let clock = periodic ? 0.5+0.09*sin(2*Double.pi*u) : t
        return Pose(action: action, time:clock, t:t, u:u, dx:sin(angle), dy:cos(angle), speed:action == .run ? 1 : action == .walk ? 0.35 : 0)
    }
}

struct Reach {
    let x,y,amount:Double
    var facing:Double? = nil
    // Choose the paw from the stable anchor, not the tracking filter residual.
    var side:Double { (facing ?? x) < 0 ? -1:1 }
}

typealias Pt = (Double,Double)
final class Pen {
    let c: CGContext
    init(_ c: CGContext) { self.c = c; c.setLineCap(.round); c.setLineJoin(.round) }
    private static var colors = [String:CGColor]()
    func color(_ hex:String) -> CGColor {
        if let col = Self.colors[hex] { return col }
        let raw = UInt64(hex, radix:16) ?? 0
        let n = hex.count == 8 ? raw : raw * 256 + 255
        func channel(_ offset:Int) -> CGFloat { CGFloat(n >> offset & 255) / 255 }
        let col = CGColor(srgbRed:channel(24),green:channel(16),blue:channel(8),alpha:channel(0))
        if Self.colors.count < 2048 { Self.colors[hex] = col }
        return col
    }
    private func finish(_ fill:String,_ stroke:String,_ w:Double) {
        if !fill.isEmpty { c.setFillColor(color(fill)) }
        if !stroke.isEmpty { c.setStrokeColor(color(stroke)); c.setLineWidth(w) }
        c.drawPath(using: fill.isEmpty ? .stroke : stroke.isEmpty ? .fill : .fillStroke)
    }
    func oval(_ x:Double,_ y:Double,_ rx:Double,_ ry:Double,_ fill:String,_ stroke:String = "",_ w:Double = 2) {
        c.addEllipse(in:CGRect(x:x-rx,y:y-ry,width:2*rx,height:2*ry))
        finish(fill,stroke,w)
    }
    func dot(_ x:Double,_ y:Double,_ r:Double,_ fill:String,_ stroke:String = "",_ w:Double = 2) {
        oval(x,y,r,r,fill,stroke,w)
    }
    private func path(_ pts:[Pt]) {
        if let p = pts.first { c.move(to:CGPoint(x:p.0,y:p.1)) }
        for p in pts.dropFirst() { c.addLine(to:CGPoint(x:p.0,y:p.1)) }
    }
    func poly(_ pts:[Pt],_ fill:String,_ stroke:String = "",_ w:Double = 2) {
        path(pts); c.closePath(); finish(fill,stroke,w)
    }
    func line(_ pts:[Pt],_ color:String,_ w:Double = 2) { path(pts); finish("",color,w) }
    func curve(_ start:Pt,_ cp1:Pt,_ cp2:Pt,_ end:Pt,_ color:String,_ w:Double = 2) {
        c.move(to:CGPoint(x:start.0,y:start.1))
        c.addCurve(to:CGPoint(x:end.0,y:end.1),control1:CGPoint(x:cp1.0,y:cp1.1),control2:CGPoint(x:cp2.0,y:cp2.1))
        finish("",color,w)
    }
    func group(_ x:Double = 0,_ y:Double = 0,_ angle:Double = 0,_ sx:Double = 1,_ sy:Double = 1,_ body:()->Void) {
        c.saveGState(); c.translateBy(x:x,y:y); c.rotate(by:angle); c.scaleBy(x:sx,y:sy)
        body(); c.restoreGState()
    }
    func alpha(_ a:Double,_ body:()->Void) {
        c.saveGState(); c.setAlpha(max(0,min(1,a))); body(); c.restoreGState()
    }
    func star(_ x:Double,_ y:Double,_ radius:Double,_ fill:String) {
        let r = radius, s = r*0.28
        poly([(x,y-r),(x+s,y-s),(x+r,y),(x+s,y+s),(x,y+r),(x-s,y+s),(x-r,y),(x-s,y-s)],fill)
    }
}

extension Pal {
    var pokemon:Bool { id.hasPrefix("dex-") }
    var dex:String { pokemon ? "#"+String(id.dropFirst(4)) : "" }
    var branched:Bool { family == "Eevee" && pokemon }
}

// A symbolic page, attached to the free paw. Never contains user content.
enum DragKind { case file, text, toy }
// The contact radius stays constant so swaps never move a paw or the cursor.
enum RollingToy:String, CaseIterable {
    case acorn, radish, yarn, lavenderYarn, beachBall, berry, cookie, moon, tennis
    var label:String {
        switch self {
        case .lavenderYarn: return "lavender yarn"
        case .beachBall: return "beach ball"
        case .tennis: return "tennis ball"
        case .berry: return "strawberry"
        default: return rawValue
        }
    }
    func draw(_ p:Pen) {
        func disk(_ fill:String,_ edge:String) { p.dot(0,0,9.5,fill,edge,1.1) }
        func leaves(_ color:String) {
            for i in -1...1 {
                p.group(0,-6,Double(i)*0.97) { p.oval(0,-2.3,1.9,4,color) }
            }
        }
        switch self {
        case .yarn, .lavenderYarn:
            let lilac = self == .lavenderYarn
            let thread = lilac ? "EAE1FF":"FFBEC0", dark = lilac ? "7660BD":"B53758"
            disk(lilac ? "B299F8":"F26A7C",dark)
            p.curve((-9,0),(-3,0),(3,-5),(3,-8),thread,1.7)
            p.curve((-8,4),(-3,3),(5,-2),(6,-6),dark,1.4)
            p.curve((-5,7),(-2,3),(5,3),(9,0),thread,1.6)
            p.curve((-6,-6),(-5,-4),(-4,-3),(-3,-3),dark,1.5)
            p.curve((1,5),(2,6),(3,7),(4,7),dark,1.4)
        case .acorn:
            p.oval(0,1.3,8.2,8.6,"F1A94E","91482C",1.2)
            p.curve((0,-7),(0,-9),(1,-10),(3,-11),"653F32",2.5)
            p.oval(0,-4.6,9.8,4.9,"84482F")
            for x in [-5.0,0,5] { p.line([(x-1,-5),(x,-3.7)],"CE8351",1.5) }
            p.oval(-4,3,1.2,2,"FFDF92")
        case .radish:
            p.curve((0,7),(0,10),(3,10),(3,11),"CF5775",1.8)
            p.oval(0,0.6,9,8.4,"FFF6DB","CD486A",1.1)
            p.oval(0,-1,9.3,7.1,"F05579")
            p.oval(-4,-1,2,1.3,"FFB6BE")
            leaves("6CA943")
        case .beachBall:
            disk("FFF8E9","59739B")
            p.group {
                p.c.addEllipse(in:CGRect(x:-9.4,y:-9.4,width:18.8,height:18.8))
                p.c.clip()
                for (i,ink) in ["FF6556","39AEE3","FFBE38"].enumerated() {
                    p.group(-2,-2,Double(i)*2*Double.pi/3) {
                        p.poly([(0,0),(5,-15),(-8,-16),(-6,-6)],ink)
                    }
                }
            }
            p.dot(-2,-2,2.4,"FFF8E9")
        case .berry:
            p.oval(0,0.4,9,9.1,"F44752","BB354C",1.1)
            for (x,y) in [(-5.0,-1.0),(0,-2),(5,-1),(-2.5,3),(3,3),(0,6.4)] {
                p.oval(x,y,0.82,1.2,"FFE79A")
            }
            leaves("419857")
        case .cookie:
            disk("F2B564","A55D38")
            for (x,y,r) in [(-4.5,-4.0,1.6),(2,-5,2),(5,1.6,1.6),(-1,0.3,1.9),(-4,5,1.5),(1.8,6,1.3)] {
                p.dot(x,y,r,"693923")
            }
        case .moon:
            disk("FFDD83","BD714A")
            for (x,y,r) in [(-4.5,-3.2,2.4),(3,-5,1.5),(4,3.5,2.9),(-3,5.2,1.2)] {
                p.dot(x,y+0.7,r,"FFF0AB")
                p.dot(x,y,r,"EAAD54")
            }
        case .tennis:
            disk("BDDD49","668D29")
            for sign in [-1.0,1] {
                p.group(0,0,0,sign,1) { p.curve((5,-7.5),(-0.8,-4),(-0.8,4),(5,7.5),"FFFFEB",1.85) }
            }
        }
    }
}

extension Pal {
    var toy:RollingToy {
        if let customToy { return customToy }
        switch id {
        case "dex-133": return .acorn
        case "bunny-2": return .radish
        case "snow": return .lavenderYarn
        case "puddle": return .beachBall
        case "clover": return .berry
        case "biscuit": return .cookie
        case "dex-092": return .moon
        case "shiba-1": return .tennis
        default: return .yarn
        }
    }
}

struct Carry {
    var toy:RollingToy = .yarn
    let kind:DragKind
    let lift,sway,beat:Double
    var side:Double
    var rotation = 0.0
    private(set) var planted:Pt? = nil
    private(set) var mount:Pt? = nil
    private(set) var offset:Double? = nil
    var grip:Pt { mount ?? (-side*10,17.5+beat+6*(1-lift)) }

    private(set) var heading = SIMD2<Double>(0,1)
    // Project a grip across the ball's local left-right axis. In profile
    // the paws overlap in x, with the far one a little higher in the view.
    mutating func holdBall(at target:Reach,dx:Double,dz:Double) {
        planted = (target.x,target.y)
        heading = SIMD2(dx,dz)
        mount = (target.x-16.5*side*dz,target.y+4.95*side*dx)
    }
    // Carry on the free forelimb. The grip travels with the shoulder
    // through profile and moves to the outside as the back turns into view.
    mutating func orient(_ dx:Double,_ dz:Double,depth:Double,height:Double) {
        if planted != nil { return }
        let rear = max(0,-dz)
        mount = (depth*dx-side*dz*(10+6*rear),height+beat+4*(1-lift)+2*rear)
        offset = 6.4*side*dz*dz+5.8*dx
    }
    mutating func attach(_ x:Double,_ y:Double) { mount = (x,y) }

    private var center:Pt {
        let pad = planted ?? (grip.0+16.5*side,grip.1)
        return (pad.0+lift*(6.4*heading.x-8.25*side*heading.y),
                pad.1+lift*(2.475*side*heading.x-4.0))
    }
    fileprivate func ball(_ p:Pen,tongue:Reach? = nil) {
        guard lift>0.008 else { return }
        let center:Pt = tongue.map { ($0.x-4*side*lift,$0.y+7*lift) } ?? self.center
        let scale = (tongue == nil ? 1.0:0.87)*lift
        p.group(center.0,center.1,rotation,scale,scale) {
            toy.draw(p)
        }
    }
    func draw(_ p:Pen,coat:String,edge:String? = nil,tongue:Reach? = nil) {
        guard lift>0.008 else { return }
        let at = tongue.map { ($0.x,$0.y) } ?? grip
        let scale = (tongue == nil ? 1.0:0.87)*lift
        if kind == .toy {
            if tongue != nil {
                ball(p,tongue:tongue)
                p.oval(at.0,at.1,3.9*scale,3.5*scale,"F56989")
                return
            }
            guard let planted else { return }
            // As the shoulders turn away, the leading edge of the torso
            // sweeps across the ball. The part outside the silhouette is
            // still visible from the pass behind the pet.
            let rear = max(0,-heading.y)
            guard rear < 0.56 else { return }
            p.group {
                if rear>0 {
                    let dir = heading.x>0 ? 1.0:-1.0
                    let x = center.0+dir*(43*rear-32)*lift
                    p.c.addRect(CGRect(x:-90,y:-90,width:180,height:180))
                    p.c.addEllipse(in:CGRect(x:x-21*lift,y:center.1-22*lift,width:42*lift,height:44*lift))
                    p.c.clip(using:.evenOdd)
                }
                // Reveal the actual pad underneath. Its visible edge slides
                // around the sphere until the far wrist is completely hidden.
                for (sign,pad) in [(side,planted),(-side,at)] {
                    let far = min(1,max(0,sign*heading.x/0.72))
                    if far>=1 { continue }
                    let x = pad.0+sign*heading.y*far*12*lift
                    let y = pad.1+far*6*lift
                    p.c.addRect(CGRect(x:-90,y:-90,width:180,height:180))
                    p.c.addEllipse(in:CGRect(x:x-4.9*lift,y:y-4.3*lift,width:9.8*lift,height:8.6*lift))
                    p.c.clip(using:.evenOdd)
                }
                ball(p)
            }
            return
        }
        p.group(at.0,at.1,sway,scale,scale) {
            let dx = tongue == nil ? (offset ?? 6.4*side) : -5.7*side
            p.group(dx,tongue == nil ? 2.0:7.5) {
                let ink = kind == .file ? "6387C7":"9476BD"
                p.poly([(-8,-10),(2,-10),(8,-4),(8,10),(-8,10)],"FFFEFC","787E96",1.15)
                p.poly([(2,-10),(2,-4),(8,-4)],"C6D8F0","787E96",0.75)
                p.line([(-4.7,-5.4),(-0.6,-5.4)],ink,1.9)
                for i in 0...2 {
                    let y = -1.0+Double(i)*3.6
                    p.line([(-4.7,y),(i==2 ? 1.5:4.6,y)],"ADB7CE",1.42)
                }
            }
        }
        if tongue != nil {
            p.oval(at.0,at.1,3.9*scale,3.5*scale,"F56989")
        } else {
            p.oval(at.0,at.1,4.4*lift,3.8*lift,coat,edge ?? "",1.15)
        }
    }
}

// Shared cues are painted once in screen space, after the character turns.
// They communicate the gesture even when the pal has its back to the viewer.
private extension Pose {
    func drawReaction(_ p:Pen) {
        let ink = "6C617F"
        if let phase = volumePhase { drawVolume(p,phase,ink) }
        switch action {
        case .dizzy:
            let k = Topple(u)
            guard k.stars > 0 else { return }
            let x = 12*k.fall, y = -52+21*k.fall
            p.alpha(0.56*k.stars) {
                p.oval(x,y,24,5.6,"","E59A40",1.3)
            }
            for i in 0..<3 {
                let q = 7*t+Double(i)*2*Double.pi/3
                let w = (4.9+1.1*sin(q))*k.stars
                p.group(x+24*cos(q),y+5.6*sin(q),q*0.52) {
                    p.star(0,0,w*1.24,"DC8529")
                    p.star(0,0,w,"FFDF57")
                }
            }
        case .gentle:
            for d in [-1.0,1.0] {
                p.alpha(pulse*pulse) {
                    p.group(d*(41+2*sin(phase*3)),0,0,d,1) {
                        p.curve((0,-10),(2,-5),(2,1),(0,6),ink,2.3)
                        p.curve((6,-6),(7,-3),(7,0),(6,3),ink,1.7)
                    }
                }
            }
        case .loading:
            for i in 0..<3 {
                let q = phase-Double(i)*0.95
                let height = pow(max(0,sin(q)),2)
                p.dot(Double(i-1)*10,-53-5*height,2.8+1.1*height,ink,"FFFAF5C0",0.9)
            }
        case .volume:
            drawVolume(p,u,ink)
        case .sleep:
            for delta in [0.0,0.42] {
                let q = (u+delta).truncatingRemainder(dividingBy:1)
                let size = 0.53+0.64*q
                p.alpha(min(1,4*sin(q*Double.pi))) {
                    p.group(24+9*q+2*sin(6*q),-9-25*q,0.14*sin(5*q),size,size) {
                        p.line([(-4,-4),(4,-4),(-4,4),(4,4)],ink,2.6)
                    }
                }
            }
        default: break
        }
    }
    private func drawVolume(_ p:Pen,_ u:Double,_ ink:String) {
        let level = min(1,max(0,outputLevel ?? 1))
        if outputLevel != nil {
            // Keep a continuous level even between the three wave counts.
            p.alpha(min(1,5*sin(.pi*u))) {
                p.line([(-13,-59),(13,-59)],"FFFAF5",7.5)
                p.line([(-13,-59),(13,-59)],"ABA4BB",5)
                if level>0 { p.line([(-13,-59),(-13+26*level,-59)],ink,5) }
            }
        }
        if level == 0 {
            p.alpha(sin(u * .pi)) {
                p.line([(32,-19),(41,-10)],ink,3)
                p.line([(32,-10),(41,-19)],ink,3)
            }
            return
        }
        for d in [-1.0,1.0] {
            for i in 0..<Int(ceil(3*level)) {
                let time = u*1.45-Double(i)*0.19
                if time<=0 || time>=1 { continue }
                let a = sin(time*Double.pi)
                let x = 33+Double(i)*7+time*6, h = 6+Double(i)*3
                p.alpha(a) {
                    p.group(d*x,-9,0,d,1) {
                        p.curve((0,-h),(5,-h/2),(5,h/2),(0,h),ink,3.3)
                        p.curve((0,-h),(5,-h/2),(5,h/2),(0,h),"FFFAF5",1.2)
                    }
                }
            }
        }
    }
}

// Both paws reach the same shallow row of keycaps. The keyboard is drawn
// behind the limbs so the pads can cover individual keys as they land.
struct TypingPaws {
    let left,right,amount:Double
    func pad(_ side:Double) -> Reach {
        let pressure = side<0 ? left:right
        return Reach(x:side*11,y:22+9*pressure,amount:amount,facing:side)
    }
    func draw(_ p:Pen) {
        p.alpha(amount) {
            func rect(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ r:Double,_ fill:String) {
                let box = CGRect(x:x,y:y,width:w,height:h)
                p.c.addPath(CGPath(roundedRect:box,cornerWidth:r,cornerHeight:r,transform:nil))
                p.c.setFillColor(p.color(fill))
                p.c.fillPath()
            }
            rect(-25,27,50,12,4,"635B83")
            rect(-25,25,50,12,4,"C2B9E8")
            for i in -3...3 {
                let press = i == -2 ? left:i == 2 ? right:0
                rect(Double(i)*6.6-2.7,27+2*press,5.4,4,1.2,press>0.4 ? "FFBE57":"FFF8F0")
            }
            rect(-9,32.5,18,2.7,1.2,"FFF8F0")
        }
    }
}
