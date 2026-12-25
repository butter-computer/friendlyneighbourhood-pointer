import AppKit
import ApplicationServices

// Query roles and actions only. No titles, values, text or screen pixels.
final class TargetProbe {
    private let queue = DispatchQueue(label:"local.nihal.pointerpals.controls",qos:.userInitiated)
    private var busy = false
    private var lastCheck = -1.0, lastTrust = -10.0
    private var trusted = false
    private var lastPoint:CGPoint?
    private var hitPoint:CGPoint?
    private static let roles:Set<String> = [
        "AXButton","AXCheckBox","AXRadioButton","AXLink","AXPopUpButton","AXMenuButton",
        "AXMenuItem","AXMenuBarItem","AXSlider","AXIncrementor","AXComboBox","AXTextField",
        "AXTextArea","AXSearchField","AXSwitch","AXDisclosureTriangle","AXTab","AXDockItem",
        "AXColorWell","AXDateField","AXScrollBar","AXHandle","AXRelevanceIndicator"
    ]
    private static func isControl(_ e:AXUIElement) -> Bool {
        var role:CFTypeRef?, enabled:CFTypeRef?, actions:CFArray?
        guard AXUIElementCopyAttributeValue(e,kAXRoleAttribute as CFString,&role) == .success,
              let name = role as? String else { return false }
        if AXUIElementCopyAttributeValue(e,kAXEnabledAttribute as CFString,&enabled) == .success,
           (enabled as? Bool) == false { return false }
        if roles.contains(name) { return true }
        if ["AXApplication","AXWindow","AXWebArea","AXScrollArea","AXMenuBar"].contains(name) { return false }
        guard AXUIElementCopyActionNames(e,&actions) == .success else { return false }
        return (actions as? [String])?.contains(kAXPressAction as String) == true
    }
    static func hit(_ point:CGPoint) -> Bool {
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system,0.035)
        var hit:AXUIElement?
        guard AXUIElementCopyElementAtPosition(system,Float(point.x),Float(point.y),&hit) == .success,
              var element = hit else { return false }
        // A label or icon can sit inside the actual button. Walk its parents
        // without sampling any neighboring pixels outside the target.
        for depth in 0..<3 {
            AXUIElementSetMessagingTimeout(element,0.025)
            if isControl(element) { return true }
            var parent:CFTypeRef?
            guard depth<2,AXUIElementCopyAttributeValue(element,kAXParentAttribute as CFString,&parent) == .success,
                  let value = parent,CFGetTypeID(value) == AXUIElementGetTypeID() else { break }
            element = value as! AXUIElement
        }
        return false
    }

    static func cursorSignalsControl(_ c:NSCursor?) -> Bool {
        guard let c else { return false }
        // System cursors can be different objects with the same geometry.
        return [NSCursor.pointingHand,.openHand,.closedHand,.iBeam,.iBeamCursorForVerticalLayout,.dragLink].contains {
            $0.hotSpot == c.hotSpot && $0.image.size == c.image.size
        }
    }

    func active(_ pos:CGPoint,now:Double,screenTop:CGFloat) -> Bool {
        if now-lastTrust>3 {
            trusted = AXIsProcessTrusted()
            lastTrust = now
        }
        if Self.cursorSignalsControl(NSCursor.currentSystem) {
            hitPoint = nil
            lastPoint = nil
            return true
        }
        guard trusted else { hitPoint = nil; return false }
        // Discard stale answers on travel. The rig eases any contact changes.
        if let hit = hitPoint, hypot(pos.x-hit.x,pos.y-hit.y)>3 { hitPoint = nil }
        let moved = pos != lastPoint
        if !busy && (moved || now-lastCheck>=0.15) {
            lastCheck = now
            lastPoint = pos
            busy = true
            let point = CGPoint(x:pos.x,y:screenTop-pos.y)
            queue.async { [weak self] in
                let found = Self.hit(point)
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.busy = false
                    guard self.lastPoint == pos else { return }
                    let cursor = NSEvent.mouseLocation
                    self.hitPoint = found && hypot(cursor.x-pos.x,cursor.y-pos.y)<=3 ? pos:nil
                }
            }
        }
        return hitPoint != nil
    }
}
