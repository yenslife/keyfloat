import AppKit

struct Key {
    let code: Int
    let label: String
    let x, y, width: CGFloat

    static let all = layout(.kick)
    static func layout(_ style: KeyboardStyle) -> [Key] {
        let air = style == .air, mac = style == .mac
        var keys = [Key]()
        func row(_ y: CGFloat, _ codes: [Int], _ names: String,
                 _ widths: [Int:CGFloat] = [:], start: CGFloat = 0) {
            var x = start
            let labels = names.split(separator: " ")
            precondition(labels.count == codes.count)
            for (i, c) in codes.enumerated() {
                if style == .kick && y == 0 && [122,96,101,117].contains(c) { x += 0.2 }
                let w = widths[c] ?? 1
                let rowY = mac ? y : y.rounded()
                keys.append(Key(code:c, label:String(labels[i]), x:(mac ? 66 : 36)+x*60,
                    y:style == .kick ? 36+y*60 : 48+rowY*60, width:w*60))
                x += w
            }
            precondition(x <= 16.01)
        }
        if mac {
            row(0,[53,122,120,99,118,96,97,98,100,101,109,103,111,999],
                "esc F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 _",[53:1.75,999:1.25])
        } else if air {
            row(0,[53,122,120,99,118,96,97,98,100,101,109,103,111,105,117],
                "_ F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 ⌗ _")
        } else {
            row(0,[53,122,120,99,118,96,97,98,100,101,109,103,111,117],
            "esc F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 del",[53:1.0])
        }
        if style != .kick {
            row(1,[50,18,19,20,21,23,22,26,28,25,29,27,24,51],
                "` 1 2 3 4 5 6 7 8 9 0 - = delete",[51:2])
            row(2,[48,12,13,14,15,17,16,32,34,31,35,33,30,42],
                "tab Q W E R T Y U I O P [ ] \\",[48:1.5,42:1.5])
            row(3,[57,0,1,2,3,5,4,38,40,37,41,39,36],
                "caps A S D F G H J K L ; ' return",[57:1.75,36:2.25])
            row(4,[56,6,7,8,9,11,45,46,43,47,44,60],
                "shift Z X C V B N M , . / shift",[56:2.25,60:mac ? 2.75 : 1.75])
            if air {
                for (i,c) in [116,121,115,119].enumerated() {
                    row(CGFloat(i+1),[c],["pgup","pgdn","home","end"][i],start:15)
                }
                row(4,[126],"↑",start:14)
                row(5,[59,58,55,49,54,63,62,123,125,124],"ctrl opt cmd _ cmd fn ctrl ← ↓ →",
                    [59:1.25,58:1.25,55:1.25,49:6.25])
            } else {
                row(5,[63,59,58,55,49,54,61],"fn ⌃ ⌥ ⌘ _ ⌘ ⌥",[55:1.25,49:5.5,54:1.25])
                row(4.75,[126],"▲",start:13)
                row(5.25,[123,125,124],"◀ ▼ ▶",start:12)
            }
        } else {
        row(1.27,[50,18,19,20,21,23,22,26,28,25,29,27,24,51,115],
            "` 1 2 3 4 5 6 7 8 9 0 - = backspace home",[51:2])
        row(2.27,[48,12,13,14,15,17,16,32,34,31,35,33,30,42,116],
            "tab Q W E R T Y U I O P [ ] \\ pgup",[48:1.5,42:1.5])
        row(3.27,[57,0,1,2,3,5,4,38,40,37,41,39,36,121],
            "caps A S D F G H J K L ; ' enter pgdn",[57:1.75,36:2.25])
        row(4.27,[56,6,7,8,9,11,45,46,43,47,44,60,126],
            "shift Z X C V B N M , . / shift ↑",[56:2.25,60:1.75])
        row(5.27,[59,58,55,49,54,63],"ctrl opt cmd _ cmd fn",
            [59:1.25,58:1.25,55:1.25,49:6.25,54:1.25,63:1.25])
        row(5.27,[123,125,124],"← ↓ →",start:13)
        }
        precondition(Set(keys.map(\.code)).count == keys.count)
        return keys
    }
}

