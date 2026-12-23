import AppKit

func color(_ n:Int) -> NSColor {
    NSColor(srgbRed:CGFloat(n>>16)/255,green:CGFloat(n>>8&255)/255,
            blue:CGFloat(n&255)/255,alpha:1)
}

func fill(_ r:CGRect,_ radius:CGFloat,_ a:Int,_ b:Int) {
    let path = NSBezierPath(roundedRect:r,xRadius:radius,yRadius:radius)
    NSGradient(starting:color(a),ending:color(b))!.draw(in:path,angle:83)
}

func label(_ value:String,_ size:CGFloat,_ weight:NSFont.Weight,_ x:CGFloat,_ y:CGFloat,_ ink:Int) {
    let style:[NSAttributedString.Key:Any] = [.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:color(ink)]
    let s = value as NSString
    s.draw(at:CGPoint(x:x-s.size(withAttributes:style).width/2,y:y),withAttributes:style)
}

func paint(_ w:Int,_ h:Int,_ scale:CGFloat,_ name:String,_ draw:()->Void) throws {
    let rep = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:Int(CGFloat(w)*scale),pixelsHigh:Int(CGFloat(h)*scale),
            bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:rep)
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x:scale,y:scale)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:name))
}

for size in [16,32,128,256,512] {
    for density in [1,2] {
        let suffix = density == 2 ? "@2x" : ""
        try paint(512,512,CGFloat(size*density)/512,".build/KeyFloat.iconset/icon_\(size)x\(size)\(suffix).png") {
            fill(CGRect(x:27,y:24,width:458,height:458),105,0x082c33,0x397f77)
            fill(CGRect(x:29,y:34,width:454,height:448),102,0x0e5558,0x54b3a5)
            fill(CGRect(x:97,y:75,width:318,height:292),62,0x103941,0x225452)
            fill(CGRect(x:98,y:105,width:316,height:277),60,0x9b978b,0xede8dc)
            fill(CGRect(x:111,y:151,width:290,height:260),55,0xeae6d8,0xffffff)
            fill(CGRect(x:117,y:157,width:278,height:248),49,0xfffdf6,0xf0efea)
            label("K",166,.bold,250,184,0x17494b)
            fill(CGRect(x:328,y:336,width:32,height:32),16,0xf09d23,0xffce55)
        }
    }
}

for scale:CGFloat in [1,2] {
    try paint(740,556,scale,scale == 1 ? "Assets/Install.png" : "Assets/Install@2x.png") {
        fill(CGRect(x:0,y:0,width:740,height:556),0,0xfaf7ef,0xe1f1ec)
        fill(CGRect(x:32,y:10,width:676,height:52),12,0xebece2,0xe8efe8)
        label("Not notarized. If you trust this copy, see Privacy & Security → Open Anyway.",14,.medium,370,37,0x244e4d)
        label("此版本未經 Apple 公證。若信任來源且出現「無法驗證」，請至「隱私權與安全性」→「強制打開」。",12,.medium,370,17,0x244e4d)
        NSGraphicsContext.current!.cgContext.translateBy(x:0,y:66)
        label("KeyFloat",43,.bold,370,413,0x103f43)
        label("Real-time 3D keyboards for macOS",15,.medium,370,391,0x436a69)
        for i in [1,2,0] {
            let x:CGFloat = [370,132,608][i], y:CGFloat = i == 0 ? 316 : 303
            let w:CGFloat = i == 0 ? 300 : 242
            let image = NSImage(contentsOfFile:"Assets/model-\(i).png")!
            let h = w*image.size.height/image.size.width
            NSGraphicsContext.saveGraphicsState()
            let transform = NSAffineTransform()
            transform.translateX(by:x,yBy:y)
            transform.rotate(byDegrees:[3,12,-6][i])
            transform.concat()
            let shadow = NSShadow()
            shadow.shadowColor = color(0x103f43).withAlphaComponent(0.32)
            shadow.shadowBlurRadius = 12
            shadow.shadowOffset = NSSize(width:0,height:-9)
            shadow.set()
            image.draw(in:CGRect(x:-w/2,y:-h/2,width:w,height:h))
            NSGraphicsContext.restoreGraphicsState()
        }
        for x:CGFloat in [204,536] {
            fill(CGRect(x:x-66,y:94,width:132,height:132),32,0xf9fbf9,0xffffff)
        }
        let arrow = NSBezierPath()
        arrow.move(to:CGPoint(x:331,y:160)); arrow.line(to:CGPoint(x:409,y:160))
        arrow.move(to:CGPoint(x:392,y:177)); arrow.line(to:CGPoint(x:409,y:160)); arrow.line(to:CGPoint(x:392,y:143))
        arrow.lineWidth = 5
        arrow.lineJoinStyle = .round
        arrow.lineCapStyle = .round
        color(0x218479).setStroke()
        arrow.stroke()
        label("Drag KeyFloat to Applications",16,.semibold,370,32,0x103f43)
        label("將 KeyFloat 拖到「應用程式」",12,.medium,370,12,0x436a69)
    }
}
