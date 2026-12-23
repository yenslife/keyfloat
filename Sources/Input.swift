import AppKit

// The tap is attached only to the main run loop, only after an explicit click.
final class Input {
    private var port: CFMachPort?
    private var source: CFRunLoopSource?
    var running: Bool { port != nil }
    var change: (Int,Bool)->Void = {_,_ in}
    var interrupted: ()->Void = {}
    var resumed: ()->Void = {}
    private var lastRetry: TimeInterval = -.infinity
    private static let modifiers: [Int:CGEventFlags] = [
        55:.maskCommand,54:.maskCommand,56:.maskShift,60:.maskShift,
        59:.maskControl,62:.maskControl,58:.maskAlternate,61:.maskAlternate,57:.maskAlphaShift,63:.maskSecondaryFn
    ]

    enum StartResult { case started, permissionNeeded, unavailable }

    func start() -> StartResult {
        if running { return .started }
        guard CGPreflightListenEventAccess() || CGRequestListenEventAccess() else { return .permissionNeeded }
        let mask = [CGEventType.keyDown,.keyUp,.flagsChanged].reduce(UInt64(0)) { $0 | (1 << $1.rawValue) }
        guard let tap = CGEvent.tapCreate(tap:.cgSessionEventTap,place:.tailAppendEventTap,
            options:.listenOnly,eventsOfInterest:mask,callback:{ _,type,event,context in
                let input = Unmanaged<Input>.fromOpaque(context!).takeUnretainedValue()
                input.receive(type,event)
                return Unmanaged.passUnretained(event)
            },userInfo:Unmanaged.passUnretained(self).toOpaque()) else { return .unavailable }
        guard let runSource = CFMachPortCreateRunLoopSource(nil,tap,0) else {
            CFMachPortInvalidate(tap)
            return .unavailable
        }
        port = tap
        source = runSource
        CFRunLoopAddSource(CFRunLoopGetMain(),source,.commonModes)
        CGEvent.tapEnable(tap:tap,enable:true)
        guard CGEvent.tapIsEnabled(tap:tap) else { stop(); return .unavailable }
        return .started
    }

    private func receive(_ type:CGEventType, _ event:CGEvent) {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            let now = ProcessInfo.processInfo.systemUptime
            if type == .tapDisabledByTimeout, let port, now-lastRetry > 10,
               CGPreflightListenEventAccess() {
                lastRetry = now
                CGEvent.tapEnable(tap:port,enable:true)
                if CGEvent.tapIsEnabled(tap:port) {
                    resumed()
                    return
                }
            }
            stop()
            interrupted()
            return
        }
        let code = Int(event.getIntegerValueField(.keyboardEventKeycode))
        if type == .flagsChanged {
            guard let mask = Self.modifiers[code] else { return }
            let held = code == 57 ? event.flags.contains(mask) :
                CGEventSource.keyState(.combinedSessionState,key:CGKeyCode(code))
            change(code,held)
        } else if type == .keyUp || type == .keyDown {
            change(code,type == .keyDown)
        }
    }

    func stop() {
        if let port { CFMachPortInvalidate(port) }
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(),source,.commonModes) }
        port = nil
        source = nil
    }
}
