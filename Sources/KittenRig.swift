import AppKit

// A short, round kitten. The head, paws and curved tail share the same coat.
func houseKitten(id:String,name:String,coat:String,ear:String,eye:String,outline:String? = nil) -> Pal {
    var cat = SoftRig()
    cat.profile = true
    cat.gait = .bound
    cat.fur = coat
    cat.contour = outline
    cat.eye = ""
    cat.head = 21.6
    cat.headY = 0.91
    cat.leg = 19.6
    cat.back = 11.8
    cat.rump = 14.4
    cat.chest = 13.4
    cat.paw = 5.15
    cat.tail = 43
    cat.plume = 4.75
    cat.curl = 1.26
    cat.bounce = 1.08
    cat.stride = 0.9
    cat.headArt = { h in
        let travel = h.a.travel ?? .preview(h.a)
        let profile = FaceTurn(h).profile
        if outline != nil {
            // Include the full portrait in the outer line on light backgrounds.
            h.scene.crown(h.center,(18.9-1.5*profile)*h.size.x,17.8*h.size.y,coat)
        }
        for side in [-1.0,1.0] {
            let twitch = h.flick*(side<0 ? 1:0.26)
            let tip = side*(14.9+2.7*twitch+0.62*h.sway)
            let y = 23.2-3.6*twitch-1.4*travel.asleep
            let z = -2-6*travel.weight*travel.fast-5*profile
            // Keep the ears behind the eye plane, including in profile.
            let depth = h.scene.project(h.center).z+18.5
            let outer = h.world(V(side*10,8,-6*profile))
            let end = h.world(V(tip,y,z))
            h.scene.span(outer,end,8.55*h.size.x,1.9*h.size.x,coat,maxDepth:depth)
            if h.a.bones { h.scene.links.append((outer,end)) }
            let inner = h.world(V(side*10.85,11.5,3.6-7*profile))
            let point = h.world(V(tip*0.97,y-3.1,z+1.6))
            h.scene.span(inner,point,4.6*h.size.x,0.92*h.size.x,ear,maxDepth:depth)
        }
    }
    cat.portrait = { p,h in
        let f = FaceTurn(h)
        let center = h.scene.project(h.center)
        let travel = h.a.travel ?? .preview(h.a)
        let g = Gesture(h.a,travel)
        let joy = h.a.action == .gentle ? h.a.pulse : max(g.nod,h.a.action == .both ? g.wave:0)
        let eyes = KittenExpression(h.a.time,sleep:max(travel.asleep,g.fall),joy:max(joy,h.a.delight,h.scene.tuck))
        p.group(center.x,center.y,f.tilt,f.sign*h.size.x,h.size.y) {
            let width = 18.5-1.5*f.profile
            let c = p.c
            if outline != nil {
                // Stay inside the common contour at the lower cheeks.
                c.addEllipse(in:CGRect(x:-width,y:-17.2,width:2*width,height:34.4))
                c.clip()
            }
            c.move(to:.init(x:0,y:-17.5))
            c.addCurve(to:.init(x:width,y:2.3),control1:.init(x:12.8,y:-17.5),control2:.init(x:width,y:-8))
            c.addCurve(to:.init(x:0,y:16.3),control1:.init(x:width+1.5,y:12),control2:.init(x:11,y:16.3))
            c.addCurve(to:.init(x:-width,y:2.3),control1:.init(x:-11,y:16.3),control2:.init(x:-width-1.5,y:12))
            c.addCurve(to:.init(x:0,y:-17.5),control1:.init(x:-width,y:-8),control2:.init(x:-12.8,y:-17.5))
            c.closePath(); c.setFillColor(p.color(coat)); c.fillPath()
            c.addEllipse(in:CGRect(x:-width,y:-17,width:width*2,height:34))
            c.clip()
            let baseline = f.baseline-1.25
            for d in [-1.0,1.0] {
                let x = f.x(d,7.45)
                let w = f.width(d)
                let visibility = d<0 ? 1-f.ease(97,115) : 1-f.ease(42,60)
                if visibility<=0.01 { continue }
                p.group(x,baseline,0,w*visibility,1) {
                    eyes.draw(p,ink:eye)
                }
            }
        }
        if id == "soot" { kittenCollar(p,h,travel) }
    }
    return Pal(id:id,name:name,family:"House Cats",stage:1,color:coat,power:"",draw:cat.draw)
}

// Blink quickly, linger a little on the happy arcs, then ease back to Honey.
struct KittenExpression {
    let shut, smile:Double
    init(_ time:Double,sleep:Double = 0,joy:Double = 0) {
        let t = time.truncatingRemainder(dividingBy:17.6)
        func pulse(_ start:Double,_ close:Double,_ hold:Double,_ open:Double)->Double {
            func ease(_ v:Double)->Double { let u = max(0,min(1,v)); return u*u*(3-2*u) }
            return ease((t-start)/close)-ease((t-start-close-hold)/open)
        }
        let blink = [1.32,5.81,9.48,9.81,14.64].reduce(0.0) { max($0,pulse($1,0.072,0.038,0.116)) }
        smile = max(joy,pulse(3.03,0.15,0.63,0.21),pulse(12.16,0.13,0.49,0.18))*(1-sleep)
        shut = max(blink,sleep,smile)
    }

    func draw(_ p:Pen,ink:String) {
        if shut < 1 {
            p.alpha(min(1,(1-shut)*2.5)) {
                p.oval(0,0.3-1.3*smile,2.38,3.02-2.42*shut,ink)
            }
        }
        if shut > 0.6 {
            let w = 1.72+1.3*smile
            let y = 0.3+0.7*smile
            let arch = 4.12*smile
            p.curve((-w,y),(-0.73*w,y-arch),(0.73*w,y-arch),(w,y),ink,(1.2+0.55*smile)*min(1,(shut-0.6)/0.4))
        }
    }
}

// A narrow band follows the kitten's neck. Only its near arc shows. The tag
// rides that same arc until it disappears around the far shoulder.
private func kittenCollar(_ p:Pen,_ h:SoftPart,_ travel:Travel) {
    let s = h.scene.s, c = h.scene.c
    let run = travel.fast*travel.weight
    let center = h.scene.project(h.center)
    let turn = s*(0.47+0.43*run)-0.08*travel.bank
    let rise = 15.7-4.0*run-s*s*(2.6-0.1*run)-1.1*travel.brace
    let swing = -0.58*h.scene.tuck*sin(h.a.phase)+0.35*travel.weight*sin(2 * .pi*travel.cycle-0.8)+0.7*travel.turnLag
    let visibility = max(0,1-2*travel.rest)*min(1,max(0,(7.3-h.scene.faceDrop)/3.1))
    guard visibility>0 else {return}
    p.group(center.x-s*(5.55+6.3*run)-1.6*c*travel.bank,center.y+rise,turn) {
        let width = 13.5-1.2*run
        let drop = 4.4-1.1*run
        p.curve((-width,0),(-width*0.58,drop),(width*0.58,drop),(width,0),"EF655C",2.35*visibility)
        let tag = min(1,max(0,(c+0.18)*3.65))*visibility
        if tag>0 {
            let u = 0.5+0.33*s
            let x = width*(2*u-1)*(1+0.74*u*(1-u))
            let y = 3*drop*u*(1-u)
            p.group(x,y,-turn+swing,tag,tag) {
                p.line([(0,0),(0,3)],"FFCB58",1.8)
                p.dot(0,3.5,2.9,"FFD16A")
                p.dot(0,4.2,0.76,"9A5329")
                p.line([(0,4.5),(0,6.35)],"9A5329",0.67)
            }
        }
    }
}
