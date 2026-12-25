import AppKit

enum PointerMode: String, CaseIterable {
    case disabled, normal, dot

    static func load(from defaults: UserDefaults) -> Self {
        if let stored = defaults.string(forKey:"pointerMode") {
            return Self(rawValue:stored) ?? .normal
        }
        // The previous Replace pointer switch hid the system cursor when on.
        return defaults.bool(forKey:"replace") ? .disabled : .normal
    }
}

// AppKit only owns the cursor while this agent is foreground. Ask the window
// server to let this connection keep it hidden while a different app is active.
// Resolve these optional symbols at runtime so a missing API never prevents launch.
final class PointerVisibility {
    private typealias Connection = @convention(c) () -> Int32
    private typealias Property = @convention(c) (Int32,Int32,CFString,CFTypeRef) -> Int32
    private typealias Visibility = @convention(c) () -> UInt32
    private let connection:Connection?
    private let property:Property?
    private let visible:Visibility?
    private var background = false
    private(set) var ownsHide = false
    private var retryAfter = 0.0

    init() {
        let symbols = UnsafeMutableRawPointer(bitPattern:-2) // RTLD_DEFAULT
        connection = dlsym(symbols,"CGSMainConnectionID").map { unsafeBitCast($0,to:Connection.self) }
        property = dlsym(symbols,"CGSSetConnectionProperty").map { unsafeBitCast($0,to:Property.self) }
        visible = dlsym(symbols,"CGCursorIsVisible").map { unsafeBitCast($0,to:Visibility.self) }
    }

    private func setBackground(_ active:Bool) {
        guard active != background, let id = connection?(),let property else {return}
        if property(id,id,"SetsCursorInBackground" as CFString,active ? kCFBooleanTrue:kCFBooleanFalse) == 0 {
            background = active
        }
    }

    func hide(now:Double) {
        guard now >= retryAfter else { return }
        if ownsHide {
            guard let visible, visible() != 0 else { return }
            // A space switch or drag can expose the cursor. Balance the old
            // request before renewing it, keeping at most one hide outstanding.
            guard CGDisplayShowCursor(CGMainDisplayID()) == .success else { return }
            ownsHide = false
        }
        setBackground(true)
        ownsHide = CGDisplayHideCursor(CGMainDisplayID()) == .success
        retryAfter = now + (ownsHide ? 0.035:0.5)
    }

    func show() {
        retryAfter = 0
        if ownsHide && CGDisplayShowCursor(CGMainDisplayID()) == .success { ownsHide = false }
        setBackground(false)
    }

    var systemVisible:Bool? { visible.map { $0() != 0 } }
}
