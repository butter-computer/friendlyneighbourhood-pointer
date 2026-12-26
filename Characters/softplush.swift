import AppKit

// The two Tagalong pets share the same head-local facial landmarks and ground rig.
let family_softplush: [Pal] = [Plush.marshmallow.pal, Plush.clover.pal]

private enum Plush: String {
    case marshmallow, clover
    var cat: Bool { self == .marshmallow }
    var coat: String { cat ? "F3EDE9":"A3A5BD" }
    var pal: Pal {
        var r = SoftRig()
        r.fur = coat
        r.gait = cat ? .canter:.bound
        r.eye = ""
        r.profile = true
        r.contour = cat ? "C8BFC5":nil
        r.head = cat ? 22.9 : 18.4
        r.headY = cat ? 0.81 : 0.92
        r.chest = cat ? 14.7:13.2
        r.rump = cat ? 15.3:14.2
        r.leg = cat ? 20.5:19.4
        r.paw = cat ? 5.05:4.5
        r.back = cat ? 10.7:9.3
        r.neck = cat ? -3.6 : -2.0
        r.tail = 0
        r.stride = cat ? 0.87:0.92
        r.bounce = cat ? 0.94:1.53
        r.headArt = head
        r.portrait = portrait
        r.bodyArt = body
        return Pal(id:rawValue,name:cat ? "Marshmallow":"Clover",family:"Plush",stage:1,color:coat,power:"",draw:r.draw)
    }

    private func body(_ b:SoftPart) {
        let tr = b.a.travel ?? .preview(b.a)
        let cycle = tr.cycle * 2 * Double.pi
        if !cat {
            b.oval(0,-2.8,10.1,10.8,11.4,9.8,"F1ECF0")
            b.oval(0,2.1+sin(cycle)*tr.weight,-18.4,6.2,6.2,5.8,"FFFFFF")
            return
        }
        // A continuous plume with a delayed tip. The curl settles onto the floor.
        var tip = b.world(V(0,4.0,-15))
        var prev = 4.9
        let rest = max(tr.rest,tr.asleep,b.scene.tuck*0.92)
        for i in 1...18 {
            let u = Double(i)/18
            let air = tr.fast*tr.weight
            let sway = 0.23*sin(b.a.time*2.5-u*2.5)+0.14*sin(cycle-u*2.9)*tr.weight
            let turn = sway-0.34*b.scene.c+rest*u*2.4
            let arc = 0.89+0.55*sin(.pi*u)-0.28*u-air*0.57+0.10*sin(b.a.time*2-u*3)
            let lift = arc*(1-rest)-rest*0.22
            var next = tip+V(sin(turn)*cos(lift),sin(lift),-cos(lift)*cos(turn))*2.05
            let width = 4.9+3.75*sin(.pi*u*0.86)
            next.y = max(width,next.y)
            b.scene.span(tip,next,prev,width,coat)
            if b.a.bones && i%3==0 {b.scene.links.append((tip,next))}
            tip = next
            prev = width
        }
        let cap = tip+V(0,5.1*(1-rest),-3.8)
        // Keep the tip inside the coat outline but in front of the undercoat.
        let behind = b.scene.project(cap).z-1.0
        b.scene.span(cap,cap,6.2,6.2,coat,maxDepth:behind)
        b.scene.add(cap,V(repeating:6.2),"DDD2D3")
    }

    private func head(_ h:SoftPart) {
        let tr = h.a.travel ?? .preview(h.a)
        let f = FaceTurn(h)
        let depth = h.scene.project(h.center).z+18
        let fast = tr.fast*tr.weight
        let cycle = 2*Double.pi*tr.cycle
        let rx = (18-1.6*f.profile)*h.size.x
        h.scene.crown(h.center,rx,17*h.size.y,coat)
        for d in [-1.0,1.0] {
            let twitch = h.flick*(d>0 ? 1:0.38)
            if cat {
                let x = d*(14.75+1.65*twitch+0.3*h.sway+tr.asleep)
                let y = 20.7-2.2*twitch-1.7*fast
                let z = -1.0-5*fast-3.8*f.profile
                let root = h.world(V(d*10.3,9,z*0.6))
                let tip = h.world(V(x,y,z))
                h.scene.span(root,tip,7.1,0.83,coat,maxDepth:depth)
                if h.a.bones { h.scene.links.append((root,tip)) }
                let left = h.world(V(d*8.25,12.2,z+4.3))
                let right = h.world(V(d*14.55,7.8,z+4.3))
                let apex = h.world(V(x*0.95,y-1.65,z+2.5))
                let visibility = 1-f.ease(51,93)
                if visibility>0.01 {
                    let mid = (left+right+apex)/3
                    h.scene.polygon([left,right,apex].map {mid+($0-mid)*visibility},"F6A9B8",depth:depth+1.5)
                }
                h.taper((d*13.9,-5.2,0),(d*21.8,-8.7,0.4),4.6,0.18,coat)
            } else {
                // Curved, round-tipped ears. Each moves around the base on the head.
                let angle = 0.18+0.05*h.sway+twitch*0.39+tr.sit*(d<0 ? 0.22:0.02)
                let pitch = 0.09+tr.weight*(0.26+0.19*cos(cycle))+0.24*fast+tr.asleep*1.13
                func point(_ u:Double,_ inner:Double)->V {
                    let sweep = pitch+0.09*u*sin(h.a.time*3.1-d)
                    return h.world(V(d*(6.25+sin(angle)*u*24),
                                     11.7+cos(angle)*cos(sweep)*u*24,
                                     -1.5-sin(sweep)*u*24+inner))
                }
                for inner in [false,true] {
                    let height = inner ? 0.72:1.0
                    let side = inner ? 2.35:0
                    var a = point(0.5-height/2,side)
                    var r = 0.08
                    for i in 1...12 {
                        let k = Double(i)*Double.pi/12
                        let end = point(0.5-height*0.5*cos(k),side)
                        let width = 0.08+sin(k)*(inner ? 2.33:4.37)
                        h.scene.span(a,end,r,width,inner ? "F0A5B5":coat,maxDepth:depth)
                        a = end
                        r = width
                    }
                }
                if h.a.bones {h.scene.links.append((point(0,0),point(1,0)))}
            }
        }
        if cat {
            let scale = 1-max(tr.asleep,tr.rest)
            if scale < 0.04 { return }
            func ring(_ v:Double)->V {
                h.center+V(16.9*sin(v),-12.7-8.35*cos(v),-5.7+12.4*cos(v))
            }
            var last = ring(0)
            for i in 1...32 {
                let v = ring(Double(i)*Double.pi/16)
                h.scene.span(last,v,2.12*scale,2.12*scale,"5FB4EE")
                last = v
            }
            let bell = ring(0)+V(0.7*sin(cycle+0.4)*tr.weight,-1.6,2.5)
            h.scene.add(bell,V(repeating:3.45*scale),"FFC93C")
            h.scene.add(bell+V(0,-0.74,3.15),V(0.92,1.29,0.6)*scale,"8A5A10")
        }
    }

    private func portrait(_ p:Pen,_ h:SoftPart) {
        let f = FaceTurn(h)
        let center = h.scene.project(h.center)
        let tr = h.a.travel ?? .preview(h.a)
        let blink = max(0,1-abs(h.a.time.truncatingRemainder(dividingBy:cat ? 2.91:2.74)-2.3)/0.115)
        let shut = max(blink,tr.asleep,h.scene.tuck,h.a.action == .gentle ? h.a.pulse:Gesture(h.a,tr).fall)
        let line = cat ? "8B7480":"2A2430"
        let ink = cat ? "1F2A44":"2A2430"
        let rx = 18-1.6*f.profile
        p.group(center.x,center.y,f.tilt,f.sign*h.size.x,h.size.y) {
            p.oval(0,0,rx,16.9,coat)
            guard f.angle < 131 else {return}
            p.c.addEllipse(in:CGRect(x:-rx,y:-17,width:rx*2,height:34)); p.c.clip()
            let base = f.baseline+0.28
            for d in [-1.0,1] {
                let x = f.x(d,cat ? 8.1:9.8)
                let w = f.width(d)
                p.group(x,base,0,w,1) {
                    p.oval(4.8*d,3.75,2.3,1.22,cat ? "F9C6CD":"D9A5B8")
                    if shut>0.83 {
                        let y = tr.asleep>0.5 ? 2.1:-2.1
                        p.curve((-3,0),(-1.8,y),(1.8,y),(3,0),cat ? "5A4A5E":ink,1.18)
                    } else {
                        p.group(0,0,0,1,1-0.95*shut) {
                            if cat {p.oval(0,0,3.99,5.05,"6CC0F5")}
                            p.oval(0,0,cat ? 2.59:3.46,cat ? 3.27:4.72,ink)
                            p.dot(-0.91*f.sign,-1.26,1.02,"FFFFFF")
                        }
                    }
                }
            }
            let mid = f.midline*0.86+5.4*f.ease(92,115)
            let sniff = cat ? 0:0.31*sin(24*h.a.time)*(1-tr.asleep)
            p.group(mid,base+3.85+sniff,0,1-0.36*f.profile,1) {
                if !cat {
                    for d in [-1.0,1] {p.oval(d*2,1.6,4.0,3.2,"F1ECF0")}
                }
                for d in [-1.0,1] {
                    p.curve((0,0.45),(0,2.24),(d*1.72,3.82),(d*3,2.48),line,0.86)
                }
                p.oval(0,0,cat ? 1.75:1.94,1.32,cat ? "F0899B":"EE8A9E")
            }
        }
    }
}
