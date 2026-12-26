import AppKit
import ApplicationServices

// Only the change in the session-wide event count matters. No keyboard
// event tap, key codes, characters, selection or field values are needed.
final class TypingProbe {
    private let queue = DispatchQueue(label:"local.nihal.pointerpals.typing",qos:.userInitiated)
    private var count = TypingProbe.keyCount
    private var lastKey = -Double.infinity, nextProbe = 0.0
    private var field:CGRect?
    private var pid:pid_t?
    private var origin:CGPoint?
    private var pending = false, generation = 0
    private var beats = KeyBeats()
    private static var keyCount:UInt32 {
        CGEventSource.counterForEventType(.combinedSessionState,eventType:.keyDown)
    }
    func cancel() {
        lastKey = -.infinity
        field = nil
        origin = nil
        pid = nil
        nextProbe = 0
        generation &+= 1
        count = Self.keyCount
    }
    func poll(_ now:Double,_ point:CGPoint,held:Bool) -> (CGRect,KeyBeats)? {
        let keys = Self.keyCount
        let changed = keys != count
        count = keys
        if held || origin.map({ hypot(point.x-$0.x,point.y-$0.y)>3 }) == true {
            if origin != nil { cancel() }
            return nil
        }
        if !changed && now-lastKey>1.45 {
            if origin != nil { cancel() }
            return nil
        }
        guard let front = NSWorkspace.shared.frontmostApplication?.processIdentifier,
              front != getpid() else { cancel(); return nil }
        if pid != front {
            cancel()
            guard changed else { return nil }
            pid = front
            origin = point
        }
        if changed && NSEvent.modifierFlags.intersection([.command,.control]).isEmpty {
            lastKey = now
            beats.strike(now)
        }
        if !pending && now>=nextProbe && now-lastKey<1.25 {
            nextProbe = now+0.14
            pending = true
            let token = generation
            queue.async { [weak self] in
                let rect = Self.focusedField(front)
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.pending = false
                    if token == self.generation { self.field = rect }
                }
            }
        }
        guard let field else { return nil }
        return (field,beats)
    }

    static func focusedField(_ pid:pid_t) -> CGRect? {
        guard AXIsProcessTrusted() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        func get(_ element:AXUIElement,_ key:String) -> CFTypeRef? {
            var value:CFTypeRef?
            guard AXUIElementCopyAttributeValue(element,key as CFString,&value) == .success else { return nil }
            return value
        }
        func element(_ value:CFTypeRef?) -> AXUIElement? {
            guard let value, CFGetTypeID(value)==AXUIElementGetTypeID() else { return nil }
            return (value as! AXUIElement)
        }
        func bounds(_ element:AXUIElement) -> CGRect? {
            var pt = CGPoint.zero, size = CGSize.zero
            guard let p = get(element,kAXPositionAttribute), CFGetTypeID(p)==AXValueGetTypeID(),
                  let s = get(element,kAXSizeAttribute), CFGetTypeID(s)==AXValueGetTypeID(),
                  AXValueGetValue(p as! AXValue,.cgPoint,&pt), AXValueGetValue(s as! AXValue,.cgSize,&size),
                  pt.x.isFinite, pt.y.isFinite, size.width.isFinite, size.height.isFinite,
                  size.width>0, size.height>0 else { return nil }
            return CGRect(origin:pt,size:size)
        }
        AXUIElementSetMessagingTimeout(app,0.04)
        guard let field = element(get(app,kAXFocusedUIElementAttribute)) else { return nil }
        AXUIElementSetMessagingTimeout(field,0.025)
        guard let role = get(field,kAXRoleAttribute) as? String,
              (get(field,kAXSubroleAttribute) as? String) != "AXSecureTextField",
              (get(field,"AXProtected") as? Bool) != true,
              (get(field,kAXEnabledAttribute) as? Bool) != false else { return nil }
        let editable = get(field,"AXEditable") as? Bool
        guard accepts(role,editable), var rect = bounds(field) else { return nil }
        // Long documents can report their full height. Clamp the top edge
        // to the visible editor and its window, in global AX coordinates.
        var node = field
        for _ in 0..<6 {
            guard let parent = element(get(node,kAXParentAttribute)) else { break }
            AXUIElementSetMessagingTimeout(parent,0.025)
            guard let role = get(parent,kAXRoleAttribute) as? String else { break }
            if ["AXWindow","AXScrollArea","AXWebArea"].contains(role), let r = bounds(parent) {
                rect = rect.intersection(r)
            }
            if role=="AXWindow" || role=="AXApplication" { break }
            node = parent
        }
        return rect.width>=12 && rect.height>=6 ? rect:nil
    }
    static func accepts(_ role:String,_ editable:Bool?) -> Bool {
        editable ?? ["AXTextArea","AXTextField","AXSearchField","AXComboBox"].contains(role)
    }
}

struct KeyBeats {
    private var left = -Double.infinity, right = -Double.infinity
    mutating func strike(_ t:Double) {
        if left<=right { left = t } else { right = t }
    }
    func pose(_ now:Double,_ pal:Pal,_ strength:Double) -> Pose {
        // Let the first stroke land just after arrival. A second paw can
        // already be lifting while the first finishes its return.
        func beat(_ t:Double) -> Double {
            let u = min(1,max(0,(now-t)/0.205))
            return pow(sin(.pi*pow(u,0.78)),2)*strength
        }
        let l = beat(left), r = beat(right)
        let pressure = max(l,r)
        var a = Pose(action:.idle,time:now,t:now,u:now.truncatingRemainder(dividingBy:3)/3,
                     dx:0,dy:1,speed:0)
        a.travel = Travel(sit:pal.id=="dex-092" ? 0:0.58*strength,taps:SIMD2(l,r)*0.48,
                          impact:pressure*0.52,lean:(l-r)*0.18)
        a.gaze = SIMD2(0.095*(r-l),-0.10*strength-0.09*pressure)
        a.typing = TypingPaws(left:l,right:r,amount:strength)
        if pal.id=="dex-092" {
            a.reach = Reach(x:10*(r-l),y:31,amount:strength*(0.36+0.64*pressure))
        }
        return a
    }
}

struct TypingPerch {
    private var position:CGPoint?
    private var mix = 0.0, last = 0.0
    var visible:Bool { position != nil }
    static func destination(_ field:CGRect,_ top:CGFloat,_ screens:[CGRect],_ scale:Double) -> CGPoint? {
        let box = CGRect(x:field.minX,y:top-field.maxY,width:field.width,height:field.height)
        guard let display = screens.max(by:{ area($0.intersection(box)) < area($1.intersection(box)) }) else { return nil }
        let visible = display.intersection(box)
        guard !visible.isEmpty else { return nil }
        let edge = min(visible.width*0.5, max(49*scale,visible.width*0.22))
        let x = min(display.maxX-53*scale,max(display.minX+53*scale,visible.maxX-edge))
        let y = min(display.maxY-61*scale,visible.maxY+39*scale)
        return CGPoint(x:x,y:max(display.minY+41*scale,y))
    }
    private static func area(_ box:CGRect) -> Double { box.isEmpty ? 0:box.width*box.height }
    mutating func frame(_ t:Double,_ home:CGPoint,_ goal:CGPoint?,reduced:Bool) -> (CGPoint,Double)? {
        let dt = min(0.05,max(0,t-last))
        last = t
        if position == nil && goal == nil { return nil }
        let start = position ?? home
        let target = goal ?? home
        let k = reduced ? 1:1-exp(-dt*21)
        mix += ((goal == nil ? 0:1)-mix)*k
        if goal == nil && mix<0.006 { position=nil; mix=0; return nil }
        let pos = CGPoint(x:start.x+(target.x-start.x)*k,y:start.y+(target.y-start.y)*k)
        position = pos
        return (pos,mix)
    }
}
