import SceneKit

final class KeyFloat: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let view = Overlay(frame:.zero)
    let panel = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],
                        backing:.buffered,defer:false)
    let input = Input()
    let defaults = CommandLine.arguments.contains("--check") ?
        UserDefaults(suiteName:"local.keyfloat.Kick75.selftest")! : UserDefaults.standard
    let controls = NSWindow(contentRect:NSRect(x:0,y:0,width:490,height:596),styleMask:[.titled,.closable,.miniaturizable],backing:.buffered,defer:false)
    let accessLabel = NSTextField(labelWithString:"")
    let live = NSButton()
    let demoButton = NSButton()
    let visibility = NSButton()
    var sliders = [String:NSSlider]()
    var readouts = [String:NSTextField]()
    let cornerMenu = NSPopUpButton()
    let screenMenu = NSPopUpButton()
    var generation = 0
    var display: NSScreen?
    var enabled = true
    var positioning = false

    func applicationDidFinishLaunching(_ notification:Notification) {
        defaults.register(defaults:["size":30,"corner":3,"tilt":3,"light":80,"pitch":38])
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.acceptsMouseMovedEvents = true
        view.breeze = !defaults.bool(forKey:"noWind")
        panel.ignoresMouseEvents = defaults.bool(forKey:"locked")
        panel.delegate = self
        display = NSScreen.screens.first { screenID($0) == defaults.string(forKey:"displayID") }
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        panel.contentView = view
        view.brightness = CGFloat(defaults.integer(forKey:"light"))/100
        view.select(KeyboardStyle(rawValue:defaults.integer(forKey:"model")) ?? .kick)
        input.change = { [weak self] code,pressed in self?.view.press(code,pressed) }
        input.resumed = { [weak self] in self?.view.reset() }
        input.interrupted = { [weak self] in
            self?.stop()
            if let self { self.accessLabel.stringValue = self.tr("監聽已中斷，請重新開啟按鍵顯示","Monitoring interrupted. Enable keys again.") }
        }
        configureControls()
        view.saveAngles = { [weak self] pitch,yaw in
            self?.defaults.set(pitch,forKey:"pitch")
            self?.defaults.set(yaw,forKey:"yaw")
            self?.syncControls()
        }
        updateIcon()
        position()
        if CommandLine.arguments.contains("--check") {
            check()
        } else {
            view.layoutSubtreeIfNeeded()
            demo()
            showControls()
        }
    }

    func modelSnapshot(_ name:String) {
        let image = view.renderer.snapshot()
        let rep = NSBitmapImageRep(data:image.tiffRepresentation!)!
        try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:".build/\(name).png"))
    }
    func check() {
        syncControls()
        controls.orderFrontRegardless()
        controls.contentView!.layoutSubtreeIfNeeded()
        let content = controls.contentView!
        for slider in sliders.values {
            precondition(content.bounds.contains(slider.convert(slider.bounds,to:content)))
        }
        controls.orderOut(nil)
        precondition(!input.running && panel.isMovableByWindowBackground && view.mouseDownCanMoveWindow)
        precondition(panel.ignoresMouseEvents == defaults.bool(forKey:"locked"))
        toggleLock()
        precondition(panel.ignoresMouseEvents)
        toggleLock()
        precondition(!panel.ignoresMouseEvents)
        let area = panel.screen!.visibleFrame
        let target = CGPoint(x:area.midX-panel.frame.width/2,y:area.midY-panel.frame.height/2)
        panel.setFrameOrigin(target)
        windowDidMove(Notification(name:NSWindow.didMoveNotification,object:panel))
        defaults.set(25,forKey:"size")
        position()
        precondition(abs(panel.frame.midX-area.midX)<3 && abs(panel.frame.midY-area.midY)<3)
        defaults.set(30,forKey:"size")
        position()
        view.layoutSubtreeIfNeeded()
        func mouse(_ type:NSEvent.EventType,_ x:CGFloat,_ y:CGFloat) -> NSEvent {
            NSEvent.mouseEvent(with:type,location:CGPoint(x:x,y:y),modifierFlags:[],
                timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:panel.windowNumber,
                context:nil,eventNumber:1,clickCount:1,pressure:1)!
        }
        view.rightMouseDown(with:mouse(.rightMouseDown,60,60))
        view.rightMouseDragged(with:mouse(.rightMouseDragged,110,80))
        view.rightMouseUp(with:mouse(.rightMouseUp,110,80))
        precondition(defaults.integer(forKey:"yaw") == 18 && defaults.integer(forKey:"pitch") == 47)
        resetView()
        view.layoutSubtreeIfNeeded()
        view.checkWind()
        for key in Key.all {
            view.press(key.code,true)
            view.press(key.code,false)
        }
        view.reset()
        _ = view.renderer.snapshot()
        view.press(3,true)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.85) { [self] in
            let key = view.model.caps[3]!
            print("Pressed height",key.presentation.position.z)
            precondition(abs(key.presentation.position.z-6)<0.1)
            modelSnapshot("window")
            view.press(3,false)
            DispatchQueue.main.asyncAfter(deadline:.now()+0.35) { [self] in
                precondition(abs(key.presentation.position.z-17)<0.1)
                for pitch in [0,65] {
                    defaults.set(pitch,forKey:"pitch")
                    defaults.set(6,forKey:"tilt")
                    position()
                    view.layoutSubtreeIfNeeded()
                    modelSnapshot("angle-\(pitch)")
                }
                checkProfiles()
                defaults.removePersistentDomain(forName:"local.keyfloat.Kick75.selftest")
                print("Overlay checked: \(Key.all.count) keys, input off")
                NSApp.terminate(nil)
            }
        }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) { position(); syncControls() }
    func applicationWillTerminate(_ notification:Notification) { input.stop() }

    func screenID(_ screen:NSScreen) -> String {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.stringValue ?? screen.localizedName
    }

    func windowDidMove(_ notification: Notification) {
        guard !positioning, panel.isVisible, let screen = panel.screen else { return }
        display = screen
        let area = screen.visibleFrame
        let frame = panel.frame
        let x = (frame.minX-area.minX)/max(1,area.width-frame.width)
        let y = (frame.minY-area.minY)/max(1,area.height-frame.height)
        defaults.set([min(1,max(0,Double(x))),min(1,max(0,Double(y)))],forKey:"placement")
        defaults.set(screenID(screen),forKey:"displayID")
        syncControls()
    }

    @objc func toggleLock() {
        view.clearWind()
        panel.ignoresMouseEvents.toggle()
        defaults.set(panel.ignoresMouseEvents,forKey:"locked")
    }

    func windowWillMove(_ notification: Notification) { view.clearWind() }

    @objc func toggleWind() {
        view.breeze.toggle()
        defaults.set(!view.breeze,forKey:"noWind")
    }

    func position() {
        positioning = true
        defer { positioning = false }
        if display == nil || !NSScreen.screens.contains(where:{$0 == display}) {
            display = NSScreen.main
        }
        guard let area = display?.visibleFrame else { return }
        let corner = defaults.integer(forKey:"corner")
        let width = min(area.height*1.5,area.width*CGFloat(defaults.integer(forKey:"size"))/94)
        view.angle = CGFloat(defaults.integer(forKey:"tilt"))
        view.pitch = CGFloat(defaults.integer(forKey:"pitch"))
        view.yaw = CGFloat(defaults.integer(forKey:"yaw"))
        let height = width*(0.46+abs(sin(view.angle * .pi/180)))
        var x = corner%2 == 0 ? area.minX+6 : area.maxX-width-6
        var y = corner<2 ? area.maxY-height-6 : area.minY+6
        if let point = defaults.array(forKey:"placement") as? [Double], point.count == 2 {
            x = area.minX + point[0]*(area.width-width)
            y = area.minY + point[1]*(area.height-height)
        }
        panel.setFrame(CGRect(x:x,y:y,width:width,height:height),display:true)
        view.needsLayout = true
        if enabled { panel.orderFrontRegardless() }
    }

    func updateIcon() {
        refreshAccess()
        NSApp.dockTile.badgeLabel = input.running ? "ON" : nil
        demoButton.isEnabled = !input.running
        live.title = input.running ? tr("停止按鍵顯示","Disable Keys") : tr("開啟按鍵顯示…","Enable Keys…")
        visibility.title = enabled ? tr("隱藏鍵盤","Hide Keyboard") : tr("顯示鍵盤","Show Keyboard")
    }

    func applicationDidBecomeActive(_ notification:Notification) { refreshAccess() }
    func refreshAccess() {
        guard !CommandLine.arguments.contains("--check") else { return }
        let authorized = CGPreflightListenEventAccess()
        accessLabel.stringValue = tr("輸入監控  ","Input Monitoring  ") + (authorized ? tr("已授權","Allowed") : tr("尚未取得授權","Not granted"))
            + tr("     ·     按鍵顯示  ","     ·     Keys  ") + (input.running ? tr("開啟","On") : tr("關閉","Off"))
    }

    func stop() {
        generation += 1
        input.stop()
        view.reset()
        updateIcon()
    }

    @objc func toggleInput() {
        if input.running { stop(); return }
        stop()
        enabled = true
        position()
        let result = input.start()
        updateIcon()
        if result != .started {
            let alert = NSAlert()
            if result == .permissionNeeded {
                alert.messageText = tr("目前這份 KeyFloat 尚未取得輸入監控權限","KeyFloat needs Input Monitoring permission")
                alert.informativeText = tr("請到「系統設定」→「隱私權與安全性」→「輸入監控」確認授權。如果剛更換簽章，請移除舊項目後加入目前的 App，再完整結束並重新開啟。","Open System Settings → Privacy & Security → Input Monitoring. If the signing identity changed, remove the old entry, add this copy, then quit and reopen KeyFloat.")
                alert.addButton(withTitle:tr("知道了","OK"))
                alert.addButton(withTitle:tr("在 Finder 顯示目前的 App","Show App in Finder"))
                if alert.runModal() == .alertSecondButtonReturn {
                    NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
                }
                return
            }
            alert.messageText = tr("已通過授權檢查，但無法啟動鍵盤事件監聽","Access granted, but keyboard monitoring failed to start")
            alert.informativeText = tr("請結束 KeyFloat 後再試一次。若持續發生，請回報 macOS 版本與這則訊息。","Quit and reopen KeyFloat. If this continues, report this message and your macOS version.")
            alert.runModal()
        }
    }

    @objc func togglePanel() {
        enabled.toggle()
        if enabled { position() } else { stop(); panel.orderOut(nil) }
        updateIcon()
    }

    @objc func demo() {
        if input.running { return }
        stop()
        enabled = true
        position()
        let id = generation
        for (index,code) in [35,15,34,45,17,3,33,49,36,123,124,53].enumerated() {
            for pressed in [true,false] {
                let delay = 0.3 + Double(index)*0.21 + (pressed ? 0 : 0.13)
                DispatchQueue.main.asyncAfter(deadline:.now()+delay) { [weak self] in
                    guard let self, self.generation == id else { return }
                    self.view.press(code,pressed)
                }
            }
        }
    }

    @objc func showControls() {
        syncControls()
        if controls.isMiniaturized { controls.deminiaturize(nil) }
        controls.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
    }

    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool {
        showControls()
        return true
    }
}

let app = NSApplication.shared
app.setActivationPolicy(CommandLine.arguments.contains("--check") ? .accessory : .regular)
let delegate = KeyFloat()
app.delegate = delegate
app.run()
