import AppKit

// Temporary control fixture, independent of the system pointer position.
func checkControls(_ output:String) {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let panel = NSPanel(contentRect:NSRect(x:38,y:90,width:260,height:92),
                        styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let button = NSButton(title:"Test",target:nil,action:nil)
    button.frame = NSRect(x:12,y:20,width:96,height:48)
    let disabled = NSButton(title:"Disabled",target:nil,action:nil)
    disabled.frame = NSRect(x:126,y:20,width:120,height:48)
    disabled.isEnabled = false
    panel.contentView?.addSubview(button)
    panel.contentView?.addSubview(disabled)
    panel.level = .floating
    panel.isReleasedWhenClosed = false
    panel.orderFrontRegardless()
    let top = NSScreen.screens.first!.frame.maxY
    func at(_ b:NSButton) -> CGPoint {
        let q = panel.convertPoint(toScreen:NSPoint(x:b.frame.midX,y:b.frame.midY))
        return CGPoint(x:q.x,y:top-q.y)
    }
    let good = at(button), bad = at(disabled), halfWidth = button.frame.width/2
    let cursorCheck = TargetProbe.cursorSignalsControl(.pointingHand) && TargetProbe.cursorSignalsControl(.iBeam) && !TargetProbe.cursorSignalsControl(.arrow)
    DispatchQueue.global(qos:.userInitiated).asyncAfter(deadline:.now()+0.3) {
        let trusted = AXIsProcessTrusted()
        let found = TargetProbe.hit(good)
        let ignored = !TargetProbe.hit(bad)
        let outside = !TargetProbe.hit(CGPoint(x:good.x-halfWidth-2,y:good.y))
        let summary = "AX trusted: \(trusted), enabled button: \(found), outside edge ignored: \(outside), disabled ignored: \(ignored), cursor fallback: \(cursorCheck)"
        DispatchQueue.main.async {
            panel.orderOut(nil)
            try! summary.write(toFile:output,atomically:true,encoding:.utf8)
            print(summary)
            app.terminate(nil)
        }
    }
    app.run()
}

// The target is the real click position in local rig coordinates. Verify
// contact on both sides, including raised paws near the top of a display.
func checkContactArt() {
    var count = 0
    for pal in catalog {
        for x in [-43.0,43.0] {
            for y in [-22.0,22.0] {
                for action in [Action.idle,.walk,.run,.left,.right,.hold,.drag] {
                    for u in [0.1,0.32,0.65,0.93] {
                        var a = Pose.sample(action,u,angle:-0.45)
                        a.reach = Reach(x:x,y:y,amount:1)
                        _ = bitmap(160,160) { p in
                            p.group(80,80) { pal.draw(p,a) }
                            let pixels = p.c.data!.assumingMemoryBound(to:UInt8.self)
                            let i = ((80+Int(y))*160+80+Int(x))*4
                            precondition(pixels[i+3]>128,"Missed cursor: \(pal.name) \(action) \(x) \(y)")
                            if pal.id == "dex-092" {
                                precondition(pixels[i]>pixels[i+2],"Tongue did not reach the cursor")
                            }
                        }
                        count += 1
                    }
                }
            }
        }
    }
    print("Verified paw and tongue contact in \(count) poses")
}

// Check the actual desktop transform at fractional point sizes and display origins.
// The same fixed pivot must serve an idle pal, either click, and a drag.
func checkAnchors() {
    let display = CGRect(x:-1600,y:180,width:1600,height:1000)
    var count = 0
    for size in [28.0,50,73,100] {
        let scale = ceil(size*1.6)/160
        for left in [0.0,33,50,70,74.5,85,108,300] {
            for top in [0.0,14,34,62,100,300] {
                let point = CGPoint(x:display.minX+left*scale,y:display.maxY-top*scale)
                // Include sub-point smoothing offsets on both axes.
                let shown = CGPoint(x:point.x+0.6,y:point.y-0.3)
                for pal in catalog {
                    let anchor = PointerAnchor(shown,display,scale,pal:pal)
                    let target = anchor.contact(point,scale:scale,amount:1)
                    let dx = (point.x-anchor.center.x)/scale
                    let dy = (anchor.center.y-point.y)/scale
                    let x = dx*cos(anchor.tilt)+dy*sin(anchor.tilt)
                    let y = dy*cos(anchor.tilt)-dx*sin(anchor.tilt)
                    precondition(hypot(x-target.x,y-target.y)<0.00001)
                    if left>120 && top>100 {
                        let home:Pt
                        switch pal.id {
                        case "dex-025": home = (21,17)
                        case "dex-092": home = (27,17+8*pow(cos(0.52),2))
                        case "biscuit": home = (15,32)
                        case "puddle": home = (20,18)
                        default: home = (23,32)
                        }
                        precondition(hypot(anchor.x-home.0,anchor.y-home.1)<0.001)
                    }
                    for action in [Action.idle,.walk,.run,.left,.right,.both,.hold,.drag] {
                        let moving = [.walk,.run,.drag].contains(action)
                        let anchor = PointerAnchor(shown,display,scale,pal:pal,movement:moving ? 1:0,pose:.sample(action,0.46,angle:0.52))
                        let target = anchor.contact(point,scale:scale,amount:1)
                        let dx = (point.x-anchor.center.x)/scale
                        let dy = (anchor.center.y-point.y)/scale
                        var pose = Pose.sample(action,0.46,angle:0.52)
                        pose.reach = target
                        if action == .drag {
                            pose.carry = Carry(kind:.file,lift:1,sway:0.25,beat:1,side:target.side)
                        }
                        _ = bitmap(160,160) { p in
                            Overlay.paint(p,CGRect(x:0,y:0,width:160,height:160),pal,pose,anchor.tilt)
                            let px = p.c.data!.assumingMemoryBound(to:UInt8.self)
                            let i = (Int(80+dy)*160+Int(80+dx))*4
                            precondition(px[i+3]>128,"\(pal.id) missed \(action) at \(left), \(top)")
                        }
                        count += 1
                    }
                }
            }
        }
    }
    precondition(DragItem.classify([.string,.fileURL]) == .file)
    precondition(DragItem.classify([.string]) == .text && DragItem.classify([]) == nil)
    precondition(KittenExpression(0.4).shut == 0)
    precondition(KittenExpression(1.41).shut == 1 && KittenExpression(1.41).smile == 0)
    precondition(KittenExpression(3.5).smile == 1 && KittenExpression(3.5,sleep:1).smile == 0)
    print("Honey eyes, blink, Sunny eyes and \(count) anchored pointer contacts passed")
}

func checkDirectionalContacts() {
    let screen = CGRect(x:0,y:0,width:1600,height:1000)
    var count = 0
    for pal in catalog {
        for degree in stride(from:0,to:360,by:10) {
            let yaw = Double(degree)*Double.pi/180
            for point in [CGPoint(x:800,y:500),CGPoint(x:5,y:500),CGPoint(x:74,y:995)] {
                for phase in [0.32,0.63] {
                    var a = Pose.sample(.left,phase,angle:yaw)
                    let anchor = PointerAnchor(point,screen,1,pal:pal,pose:a)
                    a.reach = anchor.contact(point,scale:1,amount:1)
                    _ = bitmap(160,160) { p in
                        Overlay.paint(p,CGRect(x:0,y:0,width:160,height:160),pal,a,anchor.tilt)
                        let pixels = p.c.data!.assumingMemoryBound(to:UInt8.self)
                        let i = (Int(80+anchor.center.y-point.y)*160+Int(80+point.x-anchor.center.x))*4
                        precondition(pixels[i+3]>128,"Missed \(pal.id) at \(degree) degrees, \(point)")
                    }
                    count += 1
                }
            }
        }
    }
    print("Verified \(count) contacts through a full rotation")
}

// Compare the enabled and disabled overlay at the same pose. Any changed
// pixels must stay near the actual contact and leave the pointer intact.
func checkClickFeedback() {
    let screen = CGRect(x:0,y:0,width:1400,height:900)
    var count = 0
    for pal in catalog {
        for span in [45,80,160] {
            let scale = Double(span)/160
            let point = span == 80 ? CGPoint(x:6,y:897):CGPoint(x:700,y:450)
            let center = Double(span)/2
            for action in [Action.left,.right,.both,.idle,.drag,.hold,.release,.scroll] {
                let click = [.left,.right,.both].contains(action)
                for phase in (click ? [0.12,0.36,0.9]:[0.36]) {
                    var pose = Pose.sample(action,phase,angle:span == 45 ? .pi:0.46)
                    let anchor = PointerAnchor(point,screen,scale,pal:pal,pose:pose)
                    pose.reach = anchor.contact(point,scale:scale,amount:1)
                    let dot = CGPoint(x:center+point.x-anchor.center.x,y:center+anchor.center.y-point.y)
                    func frame(_ enabled:Bool)->Data {
                        let image = bitmap(span,span) { p in
                            Overlay.paint(p,CGRect(x:0,y:0,width:span,height:span),pal,pose,anchor.tilt,
                                          dot:dot,clickFeedback:enabled,reduceMotion:span == 80)
                        }
                        return image.dataProvider!.data! as Data
                    }
                    let off = frame(false), on = frame(true)
                    precondition((off != on) == (click && phase == 0.36),"Spark timing for \(pal.id) \(action)")
                    if off != on {
                        for i in 0..<(span*span) where off[4*i+3] != on[4*i+3] {
                            let d = hypot(Double(i%span)+0.5-dot.x,Double(i/span)+0.5-dot.y)
                            precondition(d>=2 && d<20,"Spark missed target for \(pal.id)")
                        }
                    }
                    count += 1
                }
            }
        }
    }
    print("Click feedback on/off, timing and contact passed in \(count) comparisons")
}
