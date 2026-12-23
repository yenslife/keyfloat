import AppKit

extension KeyFloat {
    func configureControls() {
        let bar = NSMenu()
        let menu = NSMenu()
        bar.addItem(withTitle:"KeyFloat",action:nil,keyEquivalent:"").submenu = menu
        menu.addItem(withTitle:tr("顯示控制視窗","Show Controls"),action:#selector(showControls),keyEquivalent:",").target = self
        menu.addItem(withTitle:tr("關閉視窗","Close Window"),action:#selector(NSWindow.performClose(_:)),keyEquivalent:"w")
        menu.addItem(.separator())
        menu.addItem(withTitle:tr("結束 KeyFloat","Quit KeyFloat"),action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
        NSApp.mainMenu = bar

        controls.title = "KeyFloat"
        controls.isReleasedWhenClosed = false
        if controls.frameAutosaveName.isEmpty { controls.center() }
        controls.setFrameAutosaveName("KeyFloatControls")
        let content = controls.contentView!
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 11
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo:content.leadingAnchor,constant:24),
            stack.topAnchor.constraint(equalTo:content.topAnchor,constant:22),
            stack.trailingAnchor.constraint(equalTo:content.trailingAnchor,constant:-24),
            stack.bottomAnchor.constraint(lessThanOrEqualTo:content.bottomAnchor,constant:-20)
        ])
        func row(_ elements:NSView...) {
            let h = NSStackView(views:elements)
            h.orientation = .horizontal
            h.spacing = 9
            stack.addArrangedSubview(h)
        }
        func label(_ s:String) -> NSTextField {
            let l = NSTextField(labelWithString:s)
            l.widthAnchor.constraint(equalToConstant:90).isActive = true
            return l
        }
        func rule() {
            let line = NSBox()
            line.boxType = .separator
            stack.addArrangedSubview(line)
            line.widthAnchor.constraint(equalTo:stack.widthAnchor).isActive = true
        }
        let title = NSTextField(labelWithString:"KeyFloat")
        title.font = .systemFont(ofSize:21,weight:.semibold)
        let credit = NSTextField(labelWithString:tr("向 NuPhy 致敬  ·  非官方作品","An independent tribute to NuPhy"))
        credit.font = .systemFont(ofSize:12)
        credit.textColor = .secondaryLabelColor
        row(title,credit)
        let models = NSPopUpButton()
        models.addItems(withTitles:[tr("Kick75 · 高軸","Kick75 · High Profile"),tr("Air75 V3 · 黑色","Air75 V3 · Black"),tr("Mac 風格","Mac Style")])
        models.selectItem(at:view.model.style.rawValue)
        models.target = self
        models.action = #selector(switchModel(_:))
        row(label(tr("鍵盤","Keyboard")),models)
        let language = NSPopUpButton()
        language.addItems(withTitles:[tr("跟隨系統","System"),"繁體中文","English"])
        language.selectItem(at:defaults.integer(forKey:"language"))
        language.target = self
        language.action = #selector(switchLanguage(_:))
        row(label(tr("語言","Language")),language)
        let hint = NSTextField(labelWithString:tr("左鍵拖曳移動鍵盤，按住右鍵拖曳調整 3D 視角。","Drag to move. Right-drag to rotate the keyboard."))
        hint.textColor = .secondaryLabelColor
        stack.addArrangedSubview(hint)
        live.bezelStyle = .rounded
        live.target = self
        live.action = #selector(toggleInput)
        live.bezelColor = .controlAccentColor
        visibility.bezelStyle = .rounded
        visibility.target = self
        visibility.action = #selector(togglePanel)
        demoButton.title = tr("播放示範","Play Demo")
        demoButton.target = self
        demoButton.action = #selector(demo)
        demoButton.bezelStyle = .rounded
        row(live,demoButton,visibility)
        accessLabel.font = .systemFont(ofSize:12,weight:.medium)
        accessLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(accessLabel)
        rule()

        func slider(_ name:String,_ key:String,_ low:Double,_ high:Double) {
            let s = NSSlider(value:defaults.double(forKey:key),minValue:low,maxValue:high,
                             target:self,action:#selector(adjust(_:)))
            s.identifier = NSUserInterfaceItemIdentifier(key)
            s.isContinuous = true
            s.setAccessibilityLabel(name)
            s.widthAnchor.constraint(equalToConstant:278).isActive = true
            let n = NSTextField(labelWithString:"")
            n.font = .monospacedDigitSystemFont(ofSize:12,weight:.medium)
            n.alignment = .right
            n.widthAnchor.constraint(equalToConstant:47).isActive = true
            sliders[key] = s
            readouts[key] = n
            row(label(name),s,n)
        }
        slider(tr("大小","Size"),"size",18,40)
        slider(tr("俯視角","Pitch"),"pitch",0,65)
        slider(tr("左右視角","Yaw"),"yaw",-40,40)
        slider(tr("旋轉","Roll"),"tilt",-6,6)
        slider(tr("按鍵亮度","Key glow"),"light",0,100)

        cornerMenu.removeAllItems()
        cornerMenu.addItems(withTitles:[tr("自訂位置","Custom"),tr("左上","Top left"),tr("右上","Top right"),tr("左下","Bottom left"),tr("右下","Bottom right")])
        cornerMenu.item(at:0)?.isEnabled = false
        cornerMenu.autoenablesItems = false
        cornerMenu.target = self
        cornerMenu.action = #selector(place)
        row(label(tr("位置","Position")),cornerMenu,NSButton(title:tr("重設視角","Reset View"),target:self,action:#selector(resetView)))
        screenMenu.target = self
        screenMenu.action = #selector(changeScreen)
        if screenMenu.constraints.isEmpty { screenMenu.widthAnchor.constraint(equalToConstant:238).isActive = true }
        row(label(tr("螢幕","Display")),screenMenu)
        rule()
        let wind = NSButton(checkboxWithTitle:tr("游標風效","Cursor breeze"),target:self,action:#selector(toggleWind))
        wind.state = view.breeze ? .on : .off
        let lock = NSButton(checkboxWithTitle:tr("鎖定位置（滑鼠穿透）","Lock and pass clicks through"),target:self,action:#selector(toggleLock))
        lock.state = panel.ignoresMouseEvents ? .on : .off
        row(wind,lock)
        let note = NSTextField(labelWithString:tr("關閉視窗會保留鍵盤和按鍵顯示狀態。點 Dock 圖示可再開啟。","Closing this window keeps the overlay and input state. Reopen it from the Dock."))
        note.textColor = .secondaryLabelColor
        note.font = .systemFont(ofSize:11)
        stack.addArrangedSubview(note)
    }

    func syncControls() {
        for (key,s) in sliders {
            s.integerValue = defaults.integer(forKey:key)
            readouts[key]?.stringValue = String(s.integerValue) + (key == "size" || key == "light" ? "%" : "°")
        }
        cornerMenu.selectItem(at:defaults.object(forKey:"placement") == nil ? defaults.integer(forKey:"corner")+1 : 0)
        let names = NSScreen.screens.map(\.localizedName)
        if screenMenu.itemTitles != names {
            screenMenu.removeAllItems()
            screenMenu.addItems(withTitles:names)
        }
        if let i = NSScreen.screens.firstIndex(where:{$0 == display}) { screenMenu.selectItem(at:i) }
    }

    @objc func adjust(_ sender:NSSlider) {
        guard let key = sender.identifier?.rawValue else { return }
        defaults.set(Int(sender.doubleValue.rounded()),forKey:key)
        if key == "light" { view.brightness = CGFloat(defaults.integer(forKey:key))/100 }
        position()
        syncControls()
    }

    @objc func place() {
        guard cornerMenu.indexOfSelectedItem > 0 else { return }
        defaults.removeObject(forKey:"placement")
        defaults.set(cornerMenu.indexOfSelectedItem-1,forKey:"corner")
        position()
    }

    @objc func resetView() {
        defaults.set(38,forKey:"pitch")
        defaults.set(0,forKey:"yaw")
        defaults.set(3,forKey:"tilt")
        position()
        syncControls()
    }

    @objc func changeScreen() {
        guard NSScreen.screens.indices.contains(screenMenu.indexOfSelectedItem) else { return }
        display = NSScreen.screens[screenMenu.indexOfSelectedItem]
        defaults.set(screenID(display!),forKey:"displayID")
        position()
    }
}
