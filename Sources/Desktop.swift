import AppKit
import SwiftUI

final class Overlay: NSView {
    override var isFlipped:Bool { true }
    var pal = catalog[0], pose = Pose.sample(.idle)
    var tilt = 0.0
    var residual = CGPoint.zero
    var menuScale = 1.0
    var dot:CGPoint?
    var clickFeedback = false
    override func draw(_ rect:NSRect) {
        guard let c = NSGraphicsContext.current?.cgContext else { return }
        c.clear(bounds)
        let inset = bounds.width*(1-menuScale)/2
        Self.paint(Pen(c),bounds.insetBy(dx:inset,dy:inset).offsetBy(dx:residual.x,dy:residual.y),pal,pose,tilt,dot:dot,clickFeedback:clickFeedback,reduceMotion:NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
    }
    static func paint(_ p:Pen,_ bounds:CGRect,_ pal:Pal,_ pose:Pose,_ tilt:Double = 0,dot:CGPoint? = nil,
                      clickFeedback:Bool = false,reduceMotion:Bool = false) {
        let k = bounds.width/160
        p.group(bounds.midX,bounds.midY,tilt,k,k) {
            pal.draw(p,pose)
            if clickFeedback { PointerTap.drawSpark(p,pose,k,reduceMotion) }
        }
        // Draw in view points, outside the pal’s scale, turn and banking.
        if let dot { p.dot(dot.x,dot.y,2.25,"252433","FFFFFFE6",0.9) }
    }
}

final class Desktop: NSObject, NSApplicationDelegate, ObservableObject, NSPopoverDelegate {
    private let testing = CommandLine.arguments.contains("--check-app")
    private lazy var defaults: UserDefaults = {
        // Exercise selections and resizing without writing to the live app's preferences.
        guard testing else { return .standard }
        let isolated = UserDefaults(suiteName:"local.nihal.pointerpals.check")!
        isolated.removePersistentDomain(forName:"local.nihal.pointerpals.check")
        for key in ["pal","size","replace","pointerMode","clickFeedback"] {
            isolated.set(UserDefaults.standard.object(forKey:key),forKey:key)
        }
        return isolated
    }()
    private let panel = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    private let overlay = Overlay()
    private var motion = Motion(), timer:Timer?, status:NSStatusItem!
    private let picker = NSPopover()
    private var sessionActive = true
    private var monitors = [Any]()
    private let pointer = PointerVisibility()
    private var hidden:Bool { pointer.ownsHide }
    private var tracking = PointerTracking()
    private var ground = GroundTrack()
    private var response = PointerResponse()
    private var dragItem = DragItem()
    private lazy var reactions = SystemReactions()
    private let targets = TargetProbe()
    private let typing = TypingProbe()
    private var perch = TypingPerch()
    private var typingBeats = KeyBeats()
    private func endTyping() {
        typing.cancel()
        perch = TypingPerch()
    }
    private var reachPhase = 0.0
    private var menuFit = MenuFit()
    private var lastPoint:CGPoint?
    private var lastPaint = 0.0, lastFrame = CGRect.zero, menuOpen = false
    private var now:Double { ProcessInfo.processInfo.systemUptime }
    @Published var index = 0 { didSet { defaults.set(pal.id,forKey:"pal"); motion = Motion(); response = PointerResponse(); ground = GroundTrack(); redraw() } }
    @Published var size = 50.0 { didSet { defaults.set(size,forKey:"size"); redraw() } }
    @Published var clickFeedback = true {
        didSet {
            defaults.set(clickFeedback,forKey:"clickFeedback")
            overlay.clickFeedback = clickFeedback
            redraw()
        }
    }
    @Published var pointerMode = PointerMode.normal {
        didSet {
            defaults.set(pointerMode.rawValue,forKey:"pointerMode")
            if pointerMode == .normal { showPointer() }
            redraw()
        }
    }
    private(set) var pets = catalog
    var pal: Pal { pets[index] }

    // Load local designs at launch and on menu open. No polling or file I/O
    // in the animation loop. Resolve the selection by ID after a reorder.
    private func reloadPets() {
        guard !testing else { return }
        applyCustomPets(CustomPals.load())
    }
    private func applyCustomPets(_ local:[Pal]) {
        let saved = defaults.string(forKey:"pal")
        pets = local + catalog
        index = pets.firstIndex { $0.id == saved } ?? pets.firstIndex { $0.id == "soot" }!
    }

    func applicationDidFinishLaunching(_ n:Notification) {
        defaults.register(defaults:["size":50.0,"clickFeedback":true])
        clickFeedback = defaults.bool(forKey:"clickFeedback")
        if testing { index = catalog.firstIndex { $0.id == "soot" }! }
        else { reloadPets() }
        size = min(100,max(28,defaults.double(forKey:"size")))
        pointerMode = PointerMode.load(from:defaults)
        panel.isOpaque = false; panel.hasShadow = false; panel.backgroundColor = .clear
        panel.ignoresMouseEvents = true; panel.hidesOnDeactivate = false
        panel.level = .init(rawValue:Int(CGWindowLevelForKey(.cursorWindow))-1)
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle,.stationary]
        panel.isReleasedWhenClosed = false; panel.contentView = overlay
        status = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        if let button = status.button {
            button.toolTip = "Pawsy · Right-click to quit"
            button.image = AppIcon.menuImage()
            button.target = self
            button.action = #selector(pawPressed)
            button.sendAction(on:[.leftMouseDown,.rightMouseDown])
        }
        if testing {
            guard let badge = status.button?.image else { fatalError("No menu bar image") }
            precondition(!badge.isTemplate && badge.size.width == 19 && badge.size.height == 19)
            precondition(badge.accessibilityDescription == "Pawsy")
        }
        picker.delegate = self
        picker.behavior = .transient
        picker.animates = !testing && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let events:NSEvent.EventTypeMask = [.leftMouseDown,.rightMouseDown,.otherMouseDown,.scrollWheel]
        if let global = NSEvent.addGlobalMonitorForEvents(matching:events,handler:{ [weak self] in self?.process($0) }) { monitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching:events,handler:{ [weak self] in self?.process($0); return $0 }) { monitors.append(local) }
        let clock = Timer(timeInterval:1.0/60,repeats:true) { [weak self] _ in self?.tick() }
        timer = clock; RunLoop.main.add(clock,forMode:.common)
        NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(sessionAway),name:NSWorkspace.sessionDidResignActiveNotification,object:nil)
        NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(sessionBack),name:NSWorkspace.sessionDidBecomeActiveNotification,object:nil)
        if testing { checkApp() }
    }
    private func process(_ e:NSEvent) {
        guard !menuOpen else { return }
        if let window = e.window, window === status.button?.window { return }
        if picker.isShown {
            // Also handle clicks in this agent's own windows when it isn't the
            // active app. Never consume the event or turn dismissal into a paw tap.
            if e.type != .scrollWheel && e.window !== picker.contentViewController?.view.window {
                closePicker()
            }
            return
        }
        endTyping()
        if e.type == .scrollWheel {
            let vertical = e.scrollingDeltaY
            // Match the browser wheel convention. Scrolling down rolls right.
            motion.scroll(vertical != 0 ? -vertical:-e.scrollingDeltaX,now,momentum:!e.momentumPhase.isEmpty)
        }
        else {
            if e.type == .leftMouseDown { dragItem.begin() }
            motion.down(min(2,e.buttonNumber),NSEvent.mouseLocation,now)
        }
    }
    @objc private func sessionAway() { sessionActive = false; closePicker(); suspendPointer() }
    @objc private func sessionBack() { sessionActive = true; redraw() }
    @objc private func suspendPointer() { endTyping(); tracking = PointerTracking(); menuFit = MenuFit(); ground = GroundTrack(); response = PointerResponse(); reachPhase = 0; showPointer(); panel.orderOut(nil) }
    private func showPointer() {
        pointer.show()
    }
    private func redraw() {
        lastPaint = 0
    }
    func applicationWillTerminate(_ n:Notification) {
        timer?.invalidate()
        for monitor in monitors { NSEvent.removeMonitor(monitor) }
        suspendPointer()
    }
    private static func localPoint(_ point:CGPoint,in frame:CGRect) -> CGPoint {
        CGPoint(x:point.x-frame.minX,y:frame.maxY-point.y)
    }
    private func tick(testTarget: Bool = false, testPoint: CGPoint? = nil) {
        guard sessionActive, !menuOpen, !picker.isShown else { return }
        let pos = testPoint ?? NSEvent.mouseLocation, t = now
        let held = !testing && NSEvent.pressedMouseButtons&1 != 0
        let field = testing ? nil:typing.poll(t,pos,held:held)
        if perch.visible && (held || pos != lastPoint) { endTyping() }
        // Idle painting already runs at 30 Hz. On the intervening ticks,
        // avoid screen enumeration, cursor inspection and rig updates. Never
        // defer a new pointer sample, gesture, reach or menu transition.
        if !testing, field==nil, !perch.visible, pos==lastPoint, t-lastPaint<0.031, reachPhase==0,
           overlay.menuScale==1, overlay.pose.love==nil, overlay.pose.t>0.7,
           overlay.pose.action==motion.action, [.idle,.sit,.sleep,.lieDown].contains(motion.action) {
            if pointerMode != .normal { pointer.hide(now:t) }
            return
        }
        lastPoint=pos
        let screens=NSScreen.screens
        let screen = screens.first(where:{ $0.frame.contains(pos) }) ?? NSScreen.main
        guard let area = screen?.frame else { suspendPointer(); return }
        let width = (size*1.6).rounded(.up)
        let displayPoint = tracking.update(pos,t)
        let hover = testing ? testTarget : targets.active(pos,now:t,screenTop:screens.first?.frame.maxY ?? 0)
        let barHeight = min(44,area.maxY-(screen?.visibleFrame.maxY ?? area.maxY))
        let onBar = pos.y >= area.maxY-max(2,barHeight)
        let focus = field.flatMap { info in
            TypingPerch.destination(info.0,screens.first?.frame.maxY ?? 0,screens.map(\.visibleFrame),width/160)
        }
        let factor = menuFit.update(!testing && focus==nil && (onBar || targets.overMenu),t)
        let scale = width*factor/160
        if !testing {
            let event = reactions.poll(now:t)
            motion.systemEvent(t,busy:event.busy,volume:event.volume,level:event.level)
        }
        let sample = response.frame(motion,t,pos,displayPoint,area,pal,scale,tracking.movement,
                                    held:held,focus:hover || reachPhase>0.05,item:dragItem.update(held:held),
                                    menu:onBar || targets.overMenu)
        var pose = sample.0
        let anchor = sample.1
        ground.apply(&pose,anchor,scale:scale,pal:pal)
        let tapping = [.left,.right,.both,.hold,.drag].contains(pose.action)
        let over = tapping || hover
        let reaching = over && ![.sleep,.lieDown,.sit,.scroll,.dizzy,.gentle,.stretch,.loading,.volume].contains(pose.action)
        let desk = perch.frame(t,anchor.center,focus,reduced:NSWorkspace.shared.accessibilityDisplayShouldReduceMotion)
        // While the pal is away, release the actual cursor. A click, drag
        // or scroll always owns the very next frame at the true hotspot.
        if pointerMode != .normal && desk == nil { pointer.hide(now:t) }
        else if hidden { showPointer() }
        // Idle animation can skip a frame, but even sub-point pointer motion
        // must be reflected in the dot immediately.
        let showDot = pointerMode == .dot && hidden
        let dot = showDot ? pos:nil
        let dotChanged = dot.map { Self.localPoint($0,in:lastFrame) } != overlay.dot
        if desk == nil && factor == overlay.menuScale && !dotChanged && pose.love == nil && !reaching && reachPhase == 0 && [.sleep,.sit,.lieDown,.idle].contains(pose.action) && pose.t>0.7 && t-lastPaint < 0.031 { return }
        let dt = t-lastPaint
        let reach = PointerTap.advance(&reachPhase,dt:dt,action:pose.action,tapping:tapping,reaching:reaching)
        lastPaint = t

        var center = anchor.center
        if let (point,amount) = desk {
            reachPhase = 0
            if let field { typingBeats = field.1 }
            center = point
            pose = typingBeats.pose(t,pal,amount)
        } else if reach>0 {
            pose.reach = anchor.contact(pos,scale:scale,amount:reach)
        }
        let frame = NSRect(x:(center.x-width/2).rounded(),y:(center.y-width/2).rounded(),width:width,height:width)
        overlay.dot = dot.map { Self.localPoint($0,in:frame) }
        overlay.residual = CGPoint(x:center.x-frame.midX,y:frame.midY-center.y)
        if frame != lastFrame {
            panel.setFrame(frame,display:false); lastFrame = frame
        }
        overlay.menuScale = factor
        overlay.tilt = desk == nil ? anchor.tilt:0
        overlay.pal = pal; overlay.pose = pose
        overlay.needsDisplay = true
        if !panel.isVisible { panel.orderFrontRegardless() }
    }
    @objc private func pawPressed() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseDown || event?.modifierFlags.contains(.control) == true {
            guard let button = status.button else { return }
            menuOpen = true
            closePicker()
            suspendPointer()
            let menu = NSMenu()
            menu.addItem(withTitle:"Quit Pawsy",action:#selector(quit),keyEquivalent:"q").target = self
            menu.popUp(positioning:nil,at:NSPoint(x:0,y:button.bounds.maxY),in:button)
            menuOpen = false
            redraw()
        } else if picker.isShown {
            closePicker()
        } else {
            openPicker()
        }
    }
    private func openPicker() {
        guard let button = status.button, !picker.isShown else { return }
        suspendPointer()
        reloadPets()
        let host = NSHostingController(rootView:PalPicker(desktop:self))
        host.sizingOptions = []
        host.preferredContentSize = PalPicker.size
        picker.contentViewController = host
        picker.contentSize = PalPicker.size
        picker.show(relativeTo:button.bounds,of:button,preferredEdge:.minY)
        picker.contentViewController?.view.window?.makeKey()
    }
    func closePicker() { picker.performClose(nil) }
    func popoverDidClose(_ notification:Notification) {
        // Release the tile timelines and the hosting controller between visits.
        picker.contentViewController = nil
        redraw()
    }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool {
        openPicker()
        return true
    }
}

extension Desktop {
    private func checkCustomPets() {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        precondition(CustomPals.copyPrompt(to:board))
        precondition(board.string(forType:.string) == CustomPals.prompt)
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at:temp) }
        let url = Bundle.main.url(forResource:"pebble",withExtension:"json")!
        let (pet,data) = try! CustomPals.read(url)
        let original = pal.id
        try! CustomPals.save(pet,data,in:temp)
        let file = temp.appendingPathComponent("custom-pebble.json")
        do {
            try CustomPals.save(pet,Data(),in:temp)
            fatalError("Duplicate pet overwrote the original")
        } catch { precondition((try? Data(contentsOf:file)) == data) }
        try! Data("{}".utf8).write(to:temp.appendingPathComponent("custom-invalid.json"))
        applyCustomPets(CustomPals.load(from:temp))
        precondition(pal.id == original && pets.count == catalog.count+1)
        index = 0
        applyCustomPets(CustomPals.load(from:temp))
        precondition(pal.id == "custom-pebble" && pal.toy == .berry)
        tick(testTarget:true,testPoint:CGPoint(x:175,y:150))
        precondition(overlay.pal.id == pal.id)
        try! FileManager.default.removeItem(at:file)
        applyCustomPets(CustomPals.load(from:temp))
        precondition(pets.count == catalog.count && pal.id == "soot")
        print("Custom prompt, import, duplicate protection, selection, reload and removal passed")
    }
    func checkApp() {
        checkCustomPets()
        DispatchQueue.main.asyncAfter(deadline:.now()+0.25) { [self] in
            precondition(NSApp.activationPolicy() == .accessory && !picker.isShown)
            precondition(picker.behavior == .transient && status.menu == nil)
            status.button?.performClick(nil)
            if let window = picker.contentViewController?.view.window,
               let output = ProcessInfo.processInfo.environment["POINTER_PALS_TEST_WINDOW"] {
                try! String(window.windowNumber).write(toFile:output,atomically:true,encoding:.utf8)
            }
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+1.45) { [self] in
            guard let view = picker.contentViewController?.view, picker.isShown else { fatalError("Menu bar picker unavailable") }
            precondition(!panel.isVisible && !hidden && view.bounds.size == PalPicker.size)
            guard let anchor = status.button?.window?.frame, let frame = view.window?.frame else { fatalError("No status anchor") }
            precondition(frame.minX < anchor.midX && frame.maxX > anchor.midX && frame.midY < anchor.minY)
            print("Popover size \(view.bounds.size) anchored below menu-bar button")
            status.button?.performClick(nil)
            precondition(!picker.isShown)
            openPicker()
            precondition(picker.isShown)
            // Let AppKit finish registering the reopened popover before sending input.
            DispatchQueue.main.asyncAfter(deadline:.now()+0.16) { [self] in
                checkDismissal()
            }
        }
    }
    private func checkDismissal() {
        precondition(picker.isShown,"Picker closed before the test click")
        // Deliver a click only to a private test panel, never to another app.
        let outside = NSPanel(contentRect:NSRect(x:60,y:60,width:36,height:36),
                              styleMask:[.nonactivatingPanel,.borderless],backing:.buffered,defer:false)
        outside.alphaValue = 0.01
        outside.isReleasedWhenClosed = false
        outside.orderFrontRegardless()
        for kind in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let click = NSEvent.mouseEvent(with:kind,location:NSPoint(x:10,y:10),modifierFlags:[],
                                           timestamp:now,windowNumber:outside.windowNumber,context:nil,
                                           eventNumber:1,clickCount:1,pressure:1)!
            NSApp.sendEvent(click)
        }
        DispatchQueue.main.asyncAfter(deadline:.now()+0.25) { [self, outside] in
            outside.orderOut(nil)
            precondition(!picker.isShown, "Outside click did not dismiss the picker")
            print("Outside click dismissed the popover")
            checkOverlay()
        }
    }
    private func checkDot() {
        let screen = NSScreen.main!.frame
        for size in [28.0,73,100] {
            self.size = size
            for i in catalog.indices {
                index = i
                for distance in [0.5,1,6.25,34.5,74.25,168.75] {
                    let pos = CGPoint(x:screen.minX+distance,y:screen.maxY-distance)
                    tick(testTarget:true,testPoint:pos)
                    guard let dot = overlay.dot else { fatalError("Missing pointer dot") }
                    precondition(overlay.bounds.contains(dot))
                    precondition(dot.x+lastFrame.minX == pos.x && lastFrame.maxY-dot.y == pos.y)
                }
            }
        }
        print("Dot tracked \(catalog.count*18) fractional and edge positions at three sizes")
    }
    private func checkOverlay() {
        let prior = (pointerMode,size,index)
        defaults.removeObject(forKey:"pointerMode")
        for legacy in [false,true] {
            defaults.set(legacy,forKey:"replace")
            precondition(PointerMode.load(from:defaults) == (legacy ? .disabled : .normal))
        }
        pointerMode = .normal
        tick()
        precondition(panel.isVisible && panel.ignoresMouseEvents && !panel.isKeyWindow)
        precondition(monitors.count == 2)
        // Exercise the real AppKit scroll handler without posting to other apps.
        for delta:Int32 in [24,-24] {
            motion = Motion()
            let point = NSEvent.mouseLocation
            _ = motion.frame(now,point,held:false)
            let wheel = CGEvent(scrollWheelEvent2Source:nil,units:.pixel,wheelCount:1,wheel1:delta,wheel2:0,wheel3:0)!
            process(NSEvent(cgEvent:wheel)!)
            let sample = motion.frame(now+Action.scroll.duration*0.25,point,held:false)
            precondition(sample.action == .scroll && (delta < 0 ? sample.u<0.5 : sample.u>0.5))
        }
        print("Both signed AppKit wheel events passed")
        for i in catalog.indices {
            index = i
            tick()
            precondition(overlay.pal.id == catalog[i].id)
            precondition(defaults.string(forKey:"pal") == catalog[i].id)
        }
        for value in [28.0,50,100] {
            size = value
            tick()
            precondition(overlay.bounds.width == (value*1.6).rounded(.up))
        }
        var didHide = false
        for mode in PointerMode.allCases {
            pointerMode = mode
            precondition(PointerMode.load(from:defaults) == mode)
            for i in catalog.indices {
                index = i
                tracking = PointerTracking()
                let fixedPoint = NSEvent.mouseLocation
                reachPhase = 0
                tick(testPoint:fixedPoint)
                let before = lastFrame
                precondition(hidden == (mode != .normal))
                let expected = mode == .dot ? Self.localPoint(fixedPoint,in:before) : nil
                precondition(overlay.dot == expected)
                reachPhase = 1
                tick(testTarget:true,testPoint:fixedPoint)
                precondition(overlay.dot == expected)
                precondition(lastFrame == before, "Overlay moved on hover for " + pal.name)
                guard let reach = overlay.pose.reach else { fatalError("Missing reach for " + pal.id) }
                precondition(reach.amount == 1 && hypot(reach.x,reach.y)<=53.01)
                reachPhase = 0
                tick()
                precondition(overlay.pose.reach == nil)
            }
            if mode != .normal {
                didHide = hidden
                precondition(didHide)
                print("WindowServer reported hidden: \(pointer.systemVisible == false)")
            }
        }
        let original = clickFeedback
        for enabled in [false,true] {
            clickFeedback = enabled
            precondition(defaults.bool(forKey:"clickFeedback") == enabled && overlay.clickFeedback == enabled)
        }
        clickFeedback = original
        print("Click feedback preference and overlay switch passed")
        checkDot()
        reachPhase = 0
        pointerMode = .normal
        tick()
        precondition(!hidden && overlay.pose.reach == nil && overlay.dot == nil)
        print("Hover and retract verified in all three pointer modes for every pal")
        index = prior.2; size = prior.1; pointerMode = prior.0
        defaults.removePersistentDomain(forName:"local.nihal.pointerpals.check")
        print("Menu bar only, pointer menu, reopen, all selections, size range and cursor restoration passed. CG hide success: \(didHide)")
        let then = clock()
        DispatchQueue.main.asyncAfter(deadline:.now()+2.0) { [self] in
            print("Two-second background check: \(Double(clock()-then)/Double(CLOCKS_PER_SEC)*50) percent CPU")
            quit()
        }
    }
}

// Soot's front-facing idle pose has dark fur and opaque eyes. Translucent
// pixels should only contain antialiasing.
func checkSilhouetteEdges() {
    guard let soot = catalog.first(where: { $0.id == "soot" }) else { return }
    for size in [48,80,160,320] {
        let bounds = CGRect(x:0,y:0,width:size,height:size)
        _ = bitmap(size,size) { pen in
            Overlay.paint(pen,bounds,soot,.sample(.idle,0.32,angle:0.0))
            let data = pen.c.data!.assumingMemoryBound(to:UInt8.self)
            var edges = 0
            for i in stride(from:0,to:size*size*4,by:4) {
                let alpha = data[i+3]
                if alpha < 8 || alpha > 210 { continue }
                edges += 1
                let bright = max(data[i],data[i+1],data[i+2])
                precondition(Int(bright)*2 <= Int(alpha)+3,"Bright fringe on Soot at \(size) px")
            }
            precondition(edges>0)
        }
    }
    print("Silhouette edge checks passed at 4 sizes")
}

func edgeSheet(_ path:String) {
    let size = 196
    let image = bitmap(4*size,2*size) { p in
        for (row,background) in ["F4F4F6","393944"].enumerated() {
            p.c.setFillColor(p.color(background))
            p.c.fill(CGRect(x:0,y:row*size,width:4*size,height:size))
            for (col,id) in ["soot","snow","bunny-2","shiba-1"].enumerated() {
                guard let pal = catalog.first(where: { $0.id == id }) else { continue }
                let box = CGRect(x:col*size-32,y:row*size-32,width:size+64,height:size+64)
                Overlay.paint(p,box,pal,.sample(.walk,0.21,angle:0.92))
            }
        }
    }
    writePNG(image,path)
}
