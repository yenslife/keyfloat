import AppKit

extension KeyFloat {
    func tr(_ zh:String, _ en:String) -> String {
        switch defaults.integer(forKey:"language") {
        case 1: return zh
        case 2: return en
        default: return Locale.preferredLanguages.first?.hasPrefix("zh") == true ? zh : en
        }
    }

    @objc func switchLanguage(_ sender:NSPopUpButton) {
        defaults.set(sender.indexOfSelectedItem,forKey:"language")
        for element in [live,visibility,demoButton,accessLabel,cornerMenu,screenMenu] as [NSView] {
            element.removeFromSuperview()
        }
        controls.contentView = NSView(frame:controls.contentView!.bounds)
        configureControls()
        syncControls()
        updateIcon()
    }

    @objc func switchModel(_ sender:NSPopUpButton) {
        guard let style = KeyboardStyle(rawValue:sender.indexOfSelectedItem) else { return }
        generation += 1
        view.select(style)
        defaults.set(style.rawValue,forKey:"model")
    }

    func checkProfiles() {
        let choice = NSPopUpButton()
        choice.addItems(withTitles:["System","繁體中文","English"])
        for i in [1,2] {
            choice.selectItem(at:i)
            switchLanguage(choice)
            controls.contentView!.layoutSubtreeIfNeeded()
            precondition(live.title == (i == 1 ? "開啟按鍵顯示…" : "Enable Keys…"))
            precondition(sliders.count == 5)
        }
        resetView()
        view.layoutSubtreeIfNeeded()
        for style in KeyboardStyle.allCases {
            view.select(style)
            let all = Key.layout(style)
            precondition(view.model.caps.count == all.count)
            for key in all {
                view.press(key.code,true)
                view.press(key.code,false)
            }
            view.reset()
            modelSnapshot("model-\(style.rawValue)")
            print("Model \(style) · \(all.count) nodes")
        }
    }
}
