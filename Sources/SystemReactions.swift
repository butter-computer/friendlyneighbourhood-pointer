import AppKit
import ApplicationServices
import CoreAudio

// The desktop consumes these signals on the main thread. Neither the audio
// driver nor another application's accessibility server runs on the frame path.
final class SystemReactions {
    private let audio = OutputChanges()
    private var volumeAt = -Double.infinity
    private var launchObserver:NSObjectProtocol?
    private var launching:NSRunningApplication?
    private var launchAt = -Double.infinity
    private var nextProbe = 0.0
    private var probing = false
    private var busy = false
    private var stalled = 0
    private var front:pid_t?

    init() {
        audio.start { [weak self] in self?.volumeAt = ProcessInfo.processInfo.systemUptime }
        // A regular application can take time to activate its first window.
        // Ignore helpers and cap the wait for apps that never report ready.
        launchObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName:NSWorkspace.willLaunchApplicationNotification,object:nil,queue:.main
        ) { [weak self] event in
            guard let app = event.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.activationPolicy == .regular else { return }
            self?.launching = app
            self?.launchAt = ProcessInfo.processInfo.systemUptime
        }
    }
    deinit {
        if let launchObserver { NSWorkspace.shared.notificationCenter.removeObserver(launchObserver) }
    }

    func poll(now:Double) -> (busy:Bool,volume:Bool) {
        let changed = now-volumeAt < 0.35
        volumeAt = -.infinity
        if let app = launching, app.isFinishedLaunching || app.isTerminated || now-launchAt > 12 {
            launching = nil
        }
        if now >= nextProbe && !probing {
            nextProbe = now+0.33
            let app = NSWorkspace.shared.frontmostApplication
            let pid = app?.processIdentifier
            if front != pid {
                front = pid; busy = false; stalled = 0
                // Some apps register their regular activation policy only
                // after willLaunch. Limit this fallback to a recent launch.
                if let app, !app.isFinishedLaunching, let date = app.launchDate,
                   date.timeIntervalSinceNow > -12 {
                    launching = app
                    launchAt = now+min(0,date.timeIntervalSinceNow)
                }
            }
            if let pid, pid != getpid() {
                probing = true
                DispatchQueue.global(qos:.utility).async { [weak self] in
                    let result = Self.checkBusy(pid)
                    DispatchQueue.main.async { [weak self] in
                        guard let self else { return }
                        self.probing = false
                        guard pid == NSWorkspace.shared.frontmostApplication?.processIdentifier else {
                            self.busy = false; self.stalled = 0
                            return
                        }
                        // Three successive timeouts distinguish an unresponsive
                        // app from a single delayed reply.
                        self.stalled = result == nil ? self.stalled+1:0
                        self.busy = result ?? (self.stalled >= 3)
                    }
                }
            }
        }
        return (busy || (launching != nil && now-launchAt >= 0.18),changed)
    }

    // Optional, same accessibility grant as hover detection. Only request
    // element references and the busy flag, never titles or text.
    private static func checkBusy(_ pid:pid_t) -> Bool? {
        guard AXIsProcessTrusted() else { return false }
        var element = AXUIElementCreateApplication(pid)
        for depth in 0..<5 {
            AXUIElementSetMessagingTimeout(element,0.09)
            var flag:CFTypeRef?
            let state = AXUIElementCopyAttributeValue(element,kAXElementBusyAttribute as CFString,&flag)
            if state == .cannotComplete { return nil }
            if (flag as? Bool) == true { return true }
            if depth == 4 { break }
            var reference:CFTypeRef?
            let key = depth == 0 ? kAXFocusedUIElementAttribute:kAXParentAttribute
            let status = AXUIElementCopyAttributeValue(element,key as CFString,&reference)
            if status == .cannotComplete { return nil }
            guard status == .success, let reference, CFGetTypeID(reference) == AXUIElementGetTypeID() else { break }
            element = reference as! AXUIElement
        }
        return false
    }
}

// Listen to output control changes only. There is no audio input, keyboard
// monitor, volume write or repeated query of the user's current volume.
private final class OutputChanges {
    private let queue = DispatchQueue(label:"local.nihal.pointerpals.output",qos:.utility)
    private let system = AudioObjectID(kAudioObjectSystemObject)
    private var output = AudioObjectID(kAudioObjectUnknown)
    private var defaultAddress = AudioObjectPropertyAddress(mSelector:kAudioHardwarePropertyDefaultOutputDevice,
        mScope:kAudioObjectPropertyScopeGlobal,mElement:kAudioObjectPropertyElementMain)
    private var addresses = [AudioObjectPropertyAddress]()
    private var onChange:AudioObjectPropertyListenerBlock?
    private lazy var onDevice:AudioObjectPropertyListenerBlock = { [weak self] _,_ in self?.connect() }

    func start(_ action:@escaping ()->Void) {
        queue.async { [self] in
            onChange = { _,_ in DispatchQueue.main.async { action() } }
            AudioObjectAddPropertyListenerBlock(system,&defaultAddress,queue,onDevice)
            connect()
        }
    }
    private func disconnect() {
        if let onChange {
            for var address in addresses {
                AudioObjectRemovePropertyListenerBlock(output,&address,queue,onChange)
            }
        }
        addresses.removeAll()
    }
    deinit {
        disconnect()
        AudioObjectRemovePropertyListenerBlock(system,&defaultAddress,queue,onDevice)
    }
    private func connect() {
        disconnect()
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system,&defaultAddress,0,nil,&size,&output) == noErr,
              output != kAudioObjectUnknown, let onChange else { return }
        // Some output devices only have separate left/right controls.
        for selector in [kAudioDevicePropertyVolumeScalar,kAudioDevicePropertyMute] {
            for channel:UInt32 in [kAudioObjectPropertyElementMain,1,2] {
                var address = AudioObjectPropertyAddress(mSelector:selector,
                    mScope:kAudioObjectPropertyScopeOutput,mElement:channel)
                if AudioObjectHasProperty(output,&address),
                   AudioObjectAddPropertyListenerBlock(output,&address,queue,onChange) == noErr {
                    addresses.append(address)
                }
            }
        }
    }
}
