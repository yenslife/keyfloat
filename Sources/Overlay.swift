import SceneKit

final class Overlay: NSView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var mouseDownCanMoveWindow: Bool { true }
    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }
    private var tracking: NSTrackingArea?
    private var previous: (point:CGPoint, time:TimeInterval)?
    private var lastGust: TimeInterval = 0
    var breeze = true {
        didSet { if !breeze { clearWind() } }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect:.zero, options:[.activeAlways,.inVisibleRect,
            .mouseEnteredAndExited,.mouseMoved], owner:self, userInfo:nil)
        addTrackingArea(area)
        tracking = area
    }

    func clearWind() {
        previous = nil
        model.suspension.removeAction(forKey:"wind")
        model.suspension.transform = SCNMatrix4Identity
        lastImpulse = -.infinity
    }

    override func mouseEntered(with event:NSEvent) { mouseMoved(with:event) }
    override func mouseExited(with event:NSEvent) { previous = nil }
    override func mouseMoved(with event:NSEvent) {
        guard breeze, window?.ignoresMouseEvents == false, NSEvent.pressedMouseButtons == 0,
              event.timestamp-lastGust > 0.022 else { return }
        let local = convert(event.locationInWindow,from:nil)
        let point = planePoint(local)
        let old = previous ?? (point:planePoint(CGPoint(x:local.x-event.deltaX,y:local.y+event.deltaY)),
                               time:event.timestamp-0.025)
        lastGust = event.timestamp
        previous = (point,event.timestamp)
        gust(from:old.point,to:point,elapsed:event.timestamp-old.time)
    }

    private(set) var model = KeyboardModel()

    func select(_ style: KeyboardStyle) {
        guard style != model.style else { return }
        reset()
        model = KeyboardModel(style)
        renderer.scene = model.scene
        renderer.pointOfView = model.camera
        orient()
    }
    let renderer = SCNView(frame:.zero)
    var brightness:CGFloat = 0.8
    var angle:CGFloat = 3
    var pitch:CGFloat = 38
    private var down = Set<Int>()

    override init(frame:NSRect) {
        super.init(frame:frame)
        renderer.backgroundColor = .clear
        renderer.scene = model.scene
        renderer.pointOfView = model.camera
        renderer.antialiasingMode = .multisampling4X
        renderer.rendersContinuously = false
        renderer.preferredFramesPerSecond = 60
        renderer.isPlaying = false
        addSubview(renderer)
    }
    required init?(coder:NSCoder) { fatalError() }
    override func hitTest(_ point:NSPoint) -> NSView? {
        bounds.contains(convert(point,from:superview)) ? self : nil
    }

    override func layout() {
        super.layout()
        renderer.frame = bounds
        orient()
        renderer.needsDisplay = true
    }

    // Intersect the camera ray with the keys' top plane in model coordinates.
    private func planePoint(_ p:CGPoint) -> CGPoint {
        let scale = 2 * model.camera.position.z * tan(25 * CGFloat.pi/360) / max(1,bounds.width)
        let eye = model.base.convertPosition(model.camera.position,from:model.suspension)
        let target = model.base.convertPosition(SCNVector3((p.x-bounds.midX)*scale,
                                                          (p.y-bounds.midY)*scale,0),from:model.suspension)
        let t = (50-eye.z)/(target.z-eye.z)
        return CGPoint(x:eye.x+(target.x-eye.x)*t,y:eye.y+(target.y-eye.y)*t)
    }


    func press(_ code:Int, _ active:Bool) {
        guard let cap = model.caps[code], active != down.contains(code) else { return }
        if active {
            down.insert(code)
            cap.eulerAngles = SCNVector3Zero
        } else { down.remove(code) }
        let p = cap.position
        // 60 model units per 19.05 mm of key pitch, about 11 for 3.5 mm of travel.
        func travel(_ height:CGFloat, _ duration:Double) -> SCNAction {
            let action = SCNAction.move(to:SCNVector3(p.x,p.y,height),duration:duration)
            action.timingMode = .easeOut
            return action
        }
        let motion = active ? travel(model.style.bottom,0.038) :
            SCNAction.sequence([travel(17.85,0.058),travel(16.8,0.037),travel(17,0.035)])
        cap.runAction(motion,forKey:"stroke")
        cap.geometry?.firstMaterial?.emission.contents = active ?
            NSColor(srgbRed:brightness,green:brightness*0.53,blue:0,alpha:1) : NSColor.black
        cap.geometry?.firstMaterial?.multiply.contents = active ?
            NSColor(srgbRed:1,green:1-0.28*brightness,blue:1-0.86*brightness,alpha:1) : NSColor.white
    }

    func reset() {
        clearWind()
        down.removeAll()
        for cap in model.caps.values {
            cap.removeAllActions()
            cap.position.z = 17
            cap.geometry?.firstMaterial?.emission.contents = NSColor.black
            cap.geometry?.firstMaterial?.multiply.contents = NSColor.white
        }
    }

    var yaw: CGFloat = 0
    var saveAngles: (Int,Int) -> Void = {_,_ in}
    private var orbit: (point: CGPoint, pitch: CGFloat, yaw: CGFloat)?
    private var lastImpulse: TimeInterval = -.infinity

    func orient() {
        model.base.eulerAngles = SCNVector3(-pitch * .pi/180,yaw * .pi/180,-angle * .pi/180)
        // Leave room for the near edge at oblique angles.
        model.camera.position.z = 2660 + abs(yaw)*6
        renderer.needsDisplay = true
    }

    override func rightMouseDown(with event:NSEvent) {
        clearWind()
        orbit = (event.locationInWindow,pitch,yaw)
    }
    override func rightMouseDragged(with event:NSEvent) {
        guard let start = orbit else { return }
        let p = event.locationInWindow
        pitch = max(0,min(65,start.pitch+(p.y-start.point.y)*0.45))
        yaw = max(-40,min(40,start.yaw+(p.x-start.point.x)*0.36))
        orient()
    }
    override func rightMouseUp(with event:NSEvent) {
        guard orbit != nil else { return }
        orbit = nil
        pitch = pitch.rounded()
        yaw = yaw.rounded()
        orient()
        saveAngles(Int(pitch),Int(yaw))
    }

    private func gust(from a:CGPoint,to b:CGPoint,elapsed:TimeInterval) {
        let now = ProcessInfo.processInfo.systemUptime
        guard orbit == nil, now-lastImpulse > 0.16,
              abs(b.x)<518, abs(b.y)<224 else { return }
        let dx = b.x-a.x, dy = b.y-a.y
        let length = hypot(dx,dy)
        guard length > 0.7 else { return }
        lastImpulse = now
        let power = min(1,0.26+length/max(0.012,elapsed)/2650)
        let x = dx/length, y = dy/length
        let offsetX = b.x/518, offsetY = b.y/224
        let torque = offsetX*y-offsetY*x
        func swing(_ v:CGFloat, _ duration:Double) -> SCNAction {
            let w = power*v
            let move = SCNAction.move(to:SCNVector3(17*x*w,12*y*w,-10*w),duration:duration)
            let turn = SCNAction.rotateTo(x:(-0.065*offsetY-0.035*y)*w,
                y:(0.055*offsetX+0.042*x)*w,z:torque*0.028*w,duration:duration)
            move.timingMode = .easeInEaseOut
            turn.timingMode = .easeInEaseOut
            return .group([move,turn])
        }
        model.suspension.runAction(.sequence([swing(1,0.105),swing(-0.36,0.17),
            swing(0.12,0.15),swing(0,0.16)]),forKey:"wind")
    }

    func checkWind() {
        gust(from:CGPoint(x:-350,y:0),to:CGPoint(x:310,y:0),elapsed:0.08)
        precondition(model.suspension.action(forKey:"wind") != nil)
        precondition(model.caps.values.allSatisfy { $0.action(forKey:"wind") == nil })
        press(3,true)
        precondition(model.suspension.action(forKey:"wind") != nil)
        precondition(model.caps[3]!.action(forKey:"stroke") != nil)
        press(3,false)
        clearWind()
    }
}
