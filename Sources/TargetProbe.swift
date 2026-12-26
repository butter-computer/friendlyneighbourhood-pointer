import AppKit
import ApplicationServices

// Only roles, enabled flags, actions and window geometry. No titles,
// control values or screen pixels are inspected.
final class TargetProbe {
    private let queue = DispatchQueue(label:"local.nihal.pointerpals.controls",qos:.userInitiated)
    private var busy = false
    private var lastCheck = -1.0, lastTrust = -10.0
    private var trusted = false
    private var lastPoint:CGPoint?
    private var hitPoint:CGPoint?
    private var menuPoint:CGPoint?
    private var menuBounds:[CGRect] = []
    // These two values are only touched on the serial worker. Some native
    // menus return AXError.noValue even with an existing Accessibility grant.
    private var cachedWindows:[CGRect] = []
    private var windowsAt = -1.0

    private func windows(at now:Double) -> [CGRect] {
        if now-windowsAt>=0.10 {
            cachedWindows = Self.menuWindows()
            windowsAt = now
        }
        return cachedWindows
    }

    private(set) var overMenu = false
    private static let menuRoles:Set<String> = [
        "AXMenuBar","AXMenu","AXMenuItem","AXMenuBarItem","AXPopUpButton","AXMenuButton","AXDockItem"
    ]
    private static let roles:Set<String> = [
        "AXButton","AXCheckBox","AXRadioButton","AXLink","AXPopUpButton","AXMenuButton",
        "AXMenuItem","AXMenuBarItem","AXSlider","AXIncrementor","AXComboBox","AXTextField",
        "AXTextArea","AXSearchField","AXSwitch","AXDisclosureTriangle","AXTab","AXDockItem",
        "AXColorWell","AXDateField","AXScrollBar","AXHandle","AXRelevanceIndicator"
    ]
    private static func isControl(_ e:AXUIElement,_ name:String) -> Bool {
        // Skip the cross-process enabled query for non-interactive containers.
        if ["AXApplication","AXWindow","AXWebArea","AXScrollArea","AXMenuBar","AXMenu"].contains(name) { return false }
        var enabled:CFTypeRef?, actions:CFArray?
        if AXUIElementCopyAttributeValue(e,kAXEnabledAttribute as CFString,&enabled) == .success,
           (enabled as? Bool) == false { return false }
        if roles.contains(name) { return true }
        guard AXUIElementCopyActionNames(e,&actions) == .success else { return false }
        return (actions as? [String])?.contains(kAXPressAction as String) == true
    }

    static func hit(_ point:CGPoint) -> Bool { inspect(point).active }

    private static func inspect(_ point:CGPoint, fallback:()->Bool = { false }) -> (active:Bool,menu:Bool) {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system,0.035)
        var hit:AXUIElement?
        guard AXUIElementCopyElementAtPosition(system,Float(point.x),Float(point.y),&hit) == .success,
              var element = hit else { return (false,fallback()) }
        // A label or icon can sit inside the actual button. Disabled menu
        // items also need space, even though they don't invite a paw tap.
        for depth in 0..<3 {
            AXUIElementSetMessagingTimeout(element,0.025)
            var role:CFTypeRef?
            if AXUIElementCopyAttributeValue(element,kAXRoleAttribute as CFString,&role) == .success,
               let name = role as? String {
                let menu = menuRoles.contains(name)
                let active = isControl(element,name)
                if active || menu { return (active,menu) }
            }
            var parent:CFTypeRef?
            guard depth<2,AXUIElementCopyAttributeValue(element,kAXParentAttribute as CFString,&parent) == .success,
                  let value = parent,CFGetTypeID(value) == AXUIElementGetTypeID() else { break }
            element = value as! AXUIElement
        }
        return (false,false)
    }

    // Without Accessibility access, native popup windows can still be
    // identified by layer and bounds. A full-screen Dock layer is a shield.
    private static func menuWindows() -> [CGRect] {
        let popup = Int(CGWindowLevelForKey(.popUpMenuWindow))
        let dock = Int(CGWindowLevelForKey(.dockWindow))
        guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly,.excludeDesktopElements],
                                                   kCGNullWindowID) as? [NSDictionary] else { return [] }
        return list.compactMap { window in
            guard let layer = window[kCGWindowLayer as String] as? Int, layer == popup || layer == dock,
                  let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation:bounds), !rect.isEmpty else { return nil }
            if layer == dock {
                let thickness = min(rect.width,rect.height)
                guard (20...220).contains(thickness), max(rect.width,rect.height)>thickness*2 else { return nil }
            }
            return rect
        }
    }

    private static let controlCursors = [NSCursor.pointingHand,.openHand,.closedHand,.iBeam,.iBeamCursorForVerticalLayout,.dragLink]
    static func cursorSignalsControl(_ c:NSCursor?) -> Bool {
        guard let c else { return false }
        // System cursors can be different objects with the same geometry.
        let hotSpot = c.hotSpot
        return controlCursors.contains {
            $0.hotSpot == hotSpot && $0.image.size == c.image.size
        }
    }

    func active(_ pos:CGPoint,now:Double,screenTop:CGFloat) -> Bool {
        if now-lastTrust>3 {
            let granted = AXIsProcessTrusted()
            if trusted != granted {
                trusted = granted
                hitPoint = nil; menuPoint = nil; menuBounds = []; lastCheck = -1
            }
            lastTrust = now
        }
        let point = CGPoint(x:pos.x,y:screenTop-pos.y)
        let signal = Self.cursorSignalsControl(NSCursor.currentSystem)
        let moved = pos != lastPoint
        if !trusted {
            // Read layer geometry off the animation thread, and hit-test the
            // cached bounds at the current point rather than an old sample.
            if !busy && now-lastCheck >= (moved || overMenu ? 0.10:0.30) {
                busy = true; lastCheck = now; lastPoint = pos
                queue.async { [weak self] in
                    let bounds = self?.windows(at:now) ?? []
                    DispatchQueue.main.async {
                        guard let self else { return }
                        self.busy = false
                        if !self.trusted { self.menuBounds = bounds }
                    }
                }
            }
            overMenu = menuBounds.contains { $0.contains(point) }
            return signal
        }
        // Keep menu scale stable across short gaps between items, but retire
        // a stale click target immediately when the pointer leaves it.
        if let hit = hitPoint, hypot(pos.x-hit.x,pos.y-hit.y)>3 { hitPoint = nil }
        if let menu = menuPoint, hypot(pos.x-menu.x,pos.y-menu.y)>32 { menuPoint = nil }
        overMenu = menuPoint != nil
        if !busy && (moved || now-lastCheck>=0.15) {
            lastCheck = now
            lastPoint = pos
            busy = true
            queue.async { [weak self] in
                let result = Self.inspect(point) {
                    self?.windows(at:now).contains { $0.contains(point) } ?? false
                }
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.busy = false
                    guard self.trusted, self.lastPoint == pos else { return }
                    let cursor = NSEvent.mouseLocation
                    let distance = hypot(cursor.x-pos.x,cursor.y-pos.y)
                    self.hitPoint = result.active && distance<=3 ? pos:nil
                    self.menuPoint = result.menu && distance<=32 ? pos:nil
                }
            }
        }
        return signal || hitPoint != nil
    }
}
