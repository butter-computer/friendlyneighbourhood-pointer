import AppKit
import ApplicationServices
import CoreAudio
import AudioToolbox

// The desktop consumes these signals on the main thread. Neither the audio
// driver nor another application's accessibility server runs on the frame path.
final class SystemReactions {
    private let audio = OutputChanges()
    private var volumeAt = -Double.infinity
    private var level:Double?
    private var launchObserver:NSObjectProtocol?
    private var launching:NSRunningApplication?
    private var launchAt = -Double.infinity
    private var nextProbe = 0.0
    private var probing = false
    private var busy = false
    private var stalled = 0
    private var front:pid_t?

    init() {
        audio.start { [weak self] value,changed in
            self?.level = value
            if changed { self?.volumeAt = ProcessInfo.processInfo.systemUptime }
        }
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

    func poll(now:Double) -> (busy:Bool,volume:Bool,level:Double?) {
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
        return (busy || (launching != nil && now-launchAt >= 0.18),changed,level)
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

// Read only the default output's control values on connection or notification.
// There is no audio capture, keyboard monitor or volume write.
private final class OutputChanges {
    private let queue = DispatchQueue(label:"local.nihal.pointerpals.output",qos:.utility)
    private let system = AudioObjectID(kAudioObjectSystemObject)
    private var output = AudioObjectID(kAudioObjectUnknown)
    private var defaultAddress = AudioObjectPropertyAddress(mSelector:kAudioHardwarePropertyDefaultOutputDevice,
        mScope:kAudioObjectPropertyScopeGlobal,mElement:kAudioObjectPropertyElementMain)
    private var addresses = [AudioObjectPropertyAddress]()
    private var onChange:AudioObjectPropertyListenerBlock?
    private var report:((Double?,Bool)->Void)?
    private lazy var onDevice:AudioObjectPropertyListenerBlock = { [weak self] _,_ in self?.connect() }

    func start(_ action:@escaping (Double?,Bool)->Void) {
        queue.async { [self] in
            report = { value,changed in DispatchQueue.main.async { action(value,changed) } }
            onChange = { [weak self] _,_ in self?.readLevel(changed:true) }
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
        output = kAudioObjectUnknown
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system,&defaultAddress,0,nil,&size,&output) == noErr,
              output != kAudioObjectUnknown, let onChange else { report?(nil,false); return }
        // Some output devices only have separate left/right controls.
        for selector in [kAudioDevicePropertyVolumeScalar,kAudioDevicePropertyMute,
                         kAudioHardwareServiceDeviceProperty_VirtualMainVolume] {
            let mainOnly = selector == kAudioHardwareServiceDeviceProperty_VirtualMainVolume
            for channel:UInt32 in 0...(mainOnly ? 0:2) {
                var address = AudioObjectPropertyAddress(mSelector:selector,
                    mScope:kAudioObjectPropertyScopeOutput,mElement:channel)
                if AudioObjectHasProperty(output,&address),
                   AudioObjectAddPropertyListenerBlock(output,&address,queue,onChange) == noErr {
                    addresses.append(address)
                }
            }
        }
        readLevel(changed:false)
    }
    private func readLevel(changed:Bool) {
        let value = Self.normalized { selector,channel in
            var address = AudioObjectPropertyAddress(mSelector:selector,
                mScope:kAudioObjectPropertyScopeOutput,mElement:channel)
            var bits:UInt32 = 0
            var size = UInt32(MemoryLayout<UInt32>.size)
            guard AudioObjectHasProperty(output,&address),
                  AudioObjectGetPropertyData(output,&address,0,nil,&size,&bits) == noErr else { return nil }
            return bits
        }
        report?(value,changed)
    }

    // A muted device retains its previous scalar. Prefer the software main
    // control, which accounts for stereo balance, then hardware main, then
    // the loudest unmuted channel. A fixed-level output can have no scalar.
    static func normalized(_ read:(AudioObjectPropertySelector,UInt32)->UInt32?) -> Double? {
        func muted(_ channel:UInt32) -> Bool { (read(kAudioDevicePropertyMute,channel) ?? 0) != 0 }
        func scalar(_ selector:AudioObjectPropertySelector,_ channel:UInt32) -> Double? {
            guard let bits = read(selector,channel) else { return nil }
            let value = Float32(bitPattern:bits)
            return value.isFinite ? min(1,max(0,Double(value))):nil
        }
        if muted(0) || (muted(1) && muted(2)) { return 0 }
        if let main = scalar(kAudioHardwareServiceDeviceProperty_VirtualMainVolume,0)
                   ?? scalar(kAudioDevicePropertyVolumeScalar,0) { return main }
        return [UInt32(1),2].compactMap { channel in
            scalar(kAudioDevicePropertyVolumeScalar,channel).map { muted(channel) ? 0:$0 }
        }.max()
    }
}
