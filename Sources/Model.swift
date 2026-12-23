import SceneKit

func tint(_ hex:Int) -> NSColor {
    NSColor(srgbRed:CGFloat(hex>>16)/255,green:CGFloat((hex>>8)&255)/255,
            blue:CGFloat(hex&255)/255,alpha:1)
}

final class KeyboardModel {
    let scene = SCNScene()
    let base = SCNNode()
    let suspension = SCNNode()
    let camera = SCNNode()
    var caps = [Int:SCNNode]()
    private var shapes = [Int:SCNGeometry]()
    private var materials = [Int:SCNMaterial]()

    func material(_ rgb:Int) -> SCNMaterial {
        if let cached = materials[rgb] { return cached }
        let m = SCNMaterial()
        m.lightingModel = .blinn
        m.diffuse.contents = tint(rgb)
        m.specular.contents = NSColor(white:0.18,alpha:1)
        m.shininess = 0.36
        materials[rgb] = m
        return m
    }

    @discardableResult
    func box(_ parent:SCNNode,_ w:CGFloat,_ h:CGFloat,_ d:CGFloat,_ r:CGFloat,
             _ rgb:Int,_ x:CGFloat,_ y:CGFloat,_ z:CGFloat) -> SCNNode {
        let geometry = SCNBox(width:w,height:h,length:d,chamferRadius:r)
        geometry.chamferSegmentCount = 4
        geometry.firstMaterial = material(rgb)
        let node = SCNNode(geometry:geometry)
        node.position = SCNVector3(x,y,z)
        parent.addChildNode(node)
        return node
    }

    func cylinder(_ radius:CGFloat,_ depth:CGFloat,_ rgb:Int,_ x:CGFloat,_ y:CGFloat,_ z:CGFloat) {
        let shape = SCNCylinder(radius:radius,height:depth)
        shape.firstMaterial = material(rgb)
        shape.radialSegmentCount = 48
        let n = SCNNode(geometry:shape)
        n.eulerAngles.x = .pi/2
        n.position = SCNVector3(x,y,z)
        base.addChildNode(n)
    }

    let style: KeyboardStyle
    init(_ style:KeyboardStyle = .kick) {
        self.style = style
        scene.rootNode.addChildNode(suspension)
        suspension.addChildNode(base)
        camera.camera = SCNCamera()
        camera.camera!.zNear = 100
        camera.camera!.zFar = 5000
        camera.camera!.projectionDirection = .horizontal
        camera.camera!.fieldOfView = 25
        camera.position.z = 2630
        scene.rootNode.addChildNode(camera)
        func lamp(_ type:SCNLight.LightType,_ intensity:CGFloat,_ x:CGFloat,_ y:CGFloat,_ z:CGFloat) {
            let n = SCNNode()
            let light = SCNLight()
            light.type = type
            light.intensity = intensity
            if type == .directional && x < 0 {
                light.castsShadow = true
                light.orthographicScale = 620
                light.zNear = 50
                light.zFar = 2500
                light.shadowMapSize = CGSize(width:2048,height:2048)
                light.shadowRadius = 5
                light.shadowSampleCount = 8
                light.shadowBias = 1.5
                light.shadowColor = NSColor(white:0.05,alpha:0.43)
                light.color = tint(0xfff8ed)
            }
            n.light = light
            n.position = SCNVector3(x,y,z)
            n.look(at:SCNVector3Zero)
            scene.rootNode.addChildNode(n)
        }
        lamp(.ambient,310,0,0,1)
        lamp(.directional,735,-680,610,1000)
        lamp(.directional,90,820,300,260)
        lamp(.directional,270,250,400,-950)
        switch style {
        case .kick: buildCase()
        case .air: airCase()
        case .mac: macCase()
        }
        for k in Key.layout(style) { makeCap(k) }
    }

    // Layered transparent perimeter around the opaque switch plate.
    private func rim(_ width:CGFloat,_ height:CGFloat,_ radius:CGFloat,_ wall:CGFloat,
                     _ z:CGFloat,_ depth:CGFloat,_ opacity:CGFloat,_ order:Int) {
        let bounds = CGRect(x:-width/2,y:-height/2,width:width,height:height)
        let path = NSBezierPath(roundedRect:bounds,xRadius:radius,yRadius:radius)
        path.append(NSBezierPath(roundedRect:bounds.insetBy(dx:wall,dy:wall),
                                xRadius:radius-wall,yRadius:radius-wall).reversed)
        let shape = SCNShape(path:path,extrusionDepth:depth)
        shape.chamferRadius = min(wall*0.4,depth*0.35)
        let m = SCNMaterial()
        m.lightingModel = .blinn
        m.diffuse.contents = tint(0xb9c1c2)
        m.specular.contents = NSColor.white
        m.shininess = 0.68
        m.transparency = opacity
        m.transparencyMode = .dualLayer
        m.writesToDepthBuffer = false
        shape.firstMaterial = m
        let node = SCNNode(geometry:shape)
        node.position.z = z
        node.renderingOrder = order
        node.castsShadow = false
        base.addChildNode(node)
    }

    private func buildCase() {
        box(base,974,390,36,16,0x888680,0,0,-21)
        box(base,978,390,10,5,0x464640,0,0,0)
        rim(1018,436,48,21,-26,38,0.46,4)
        rim(1024,440,49,23,5,36,0.32,5)
        rim(1018,434,46,3,21,4,0.53,6)
        rim(986,400,30,3,19,5,0.46,7)
        rim(1020,437,47,4,-12,4,0.52,8)
        for side:CGFloat in [-1,1] {
            for x:CGFloat in [-303,0,303] {
                box(base,217,9,8,4,0xaaa9a1,x,side*206,1)
                box(base,208,3,3,1,0xededeb,x,side*206,6)
            }
            for x:CGFloat in [-465,-158,158,465] {
                cylinder(8,37,0x918e86,x,side*205,-5)
                cylinder(6,3,0xdacbb1,x,side*205,15)
                cylinder(3,2,0x47453f,x,side*205,17)
            }
            for x:CGFloat in [-466,466] {
                cylinder(31,8,0x52b063,x,side*174,-32)
            }
        }
        cylinder(32,12,0x383936,449,158,13)
        cylinder(29,34,0xb01f13,449,158,34)
        cylinder(27,3,0xdb2b19,449,158,51)
        for i in 0..<20 {
            let a = CGFloat(i) * .pi/10
            cylinder(1.4,30,0xe8462c,449+28*cos(a),158+28*sin(a),34)
        }
        for sign:CGFloat in [-1,1] {
            box(base,42,11,8,4,0xf9452c,449,158,54).eulerAngles.z = sign * .pi/4
        }
    }

    // The normal angle moves from the vertical skirt through a soft lip
    // towards a shallow concave finger well. The centre stays clear for legends.
    private func shell(width: CGFloat) -> SCNGeometry {
        if let shape = shapes[Int(width)] { return shape }
        let profile:[(CGFloat,CGFloat,CGFloat,CGFloat)] = [
            (0,1,5,-35),(1,0,5,0),(4,0,5,8),(27,4,8,13),
            (31,5,9,24),(33,6.4,9,54),(34,8.2,9,82),
            (34.1,9.4,8,95),(33.4,13,6,98),(32.8,17,4,90)]
        var vertices = [SCNVector3]()
        var normals = [SCNVector3]()
        var occlusion = [Float]()
        var indices = [Int32]()
        let count:Int32 = 36
        for (i,(height,inset,radius,degrees)) in profile.enumerated() {
            let beta = degrees * .pi/180
            for corner in 0..<4 {
                let cx = (width/2-2-inset-radius)*(corner == 0 || corner == 3 ? 1 : -1)
                let cy = (28-inset-radius)*(corner < 2 ? 1 : -1)
                for step in 0...8 {
                    let a = (CGFloat(corner)+CGFloat(step)/8) * .pi/2
                    vertices.append(SCNVector3(cx+radius*cos(a),cy+radius*sin(a),height))
                    normals.append(SCNVector3(cos(a)*cos(beta),sin(a)*cos(beta),sin(beta)))
                    let light = Float(0.44 + 0.56 * min(1,height/32))
                    occlusion += [light,light,light,1]
                }
            }
            guard i > 0 else { continue }
            let start = Int32(i-1)*count
            for j in 0..<count {
                let a = start+j, b = start+(j+1)%count
                indices += [a,b,b+count,a,b+count,a+count]
            }
        }
        let last = Int32(profile.count-1)*count
        for i in 1..<(count-1) { indices += [last,last+i,last+i+1,0,i+1,i] }
        let ao = SCNGeometrySource(data:occlusion.withUnsafeBytes { Data($0) },semantic:.color,
            vectorCount:vertices.count,usesFloatComponents:true,componentsPerVector:4,
            bytesPerComponent:4,dataOffset:0,dataStride:16)
        let shape = SCNGeometry(sources:[SCNGeometrySource(vertices:vertices),SCNGeometrySource(normals:normals),ao],
                                elements:[SCNGeometryElement(indices:indices,primitiveType:.triangles)])
        shapes[Int(width)] = shape
        return shape
    }

    private func makeCap(_ key:Key) {
        let rgb:Int
        if style == .air {
            rgb = key.code == 53 ? 0x41ccae : key.code == 117 ? 0xf6bd26 : 0x27282b
        } else if style == .mac {
            rgb = 0x202125
        } else { switch key.code {
        case 53: rgb = 0x39ad54
        case 36: rgb = 0x1647ca
        case 49: rgb = 0xffbd30
        case 50,51,96,97,98,100,117,115,116,121,48,57,56,60,59,58,55,54,63,123...126: rgb = 0xa9b2b0
        default: rgb = 0xf3f3f4
        }
        }
        let shape:SCNGeometry
        if style == .kick { shape = shell(width:key.width).copy() as! SCNGeometry }
        else {
            let mac = style == .mac
            let h:CGFloat = mac && (123...126).contains(key.code) ? 24 : (mac ? 51 : 56)
            let body = SCNBox(width:key.width-(mac ? 9 : 4),height:h,length:mac ? 6 : 17,chamferRadius:mac ? 3 : 6)
            body.chamferSegmentCount = 5
            shape = body
        }
        let plastic = material(rgb).copy() as! SCNMaterial
        plastic.shininess = 0.14
        plastic.specular.contents = NSColor(white:0.105,alpha:1)
        shape.firstMaterial = plastic
        let n = SCNNode(geometry:shape)
        n.position = SCNVector3(key.x+key.width/2-516,194-key.y,17)
        base.addChildNode(n)
        caps[key.code] = n
        if key.label == "_" {
            if key.code != 49 { accent(key,n) }
            return
        }
        let legend: NSColor = style == .air ? tint(0xe1e0dc) : rgb == 0xf3f3f4 ? tint(0x68696b) : .white
        let label = key.label.uppercased()
        let symbol = ["1":"!","2":"@","3":"#","4":"$","5":"%","6":"^","7":"&","8":"*","9":"(","0":")","-":"_","=":"+",
            "F1":"☼","F2":"☀","F3":"▣","F4":"⌕","F5":"◉","F6":"☾","F7":"◀◀","F8":"▶","F9":"▶▶","F10":"×","F11":"−","F12":"+"]
        if let secondary = symbol[label] {
            printLegend(secondary,11,7,legend,n)
            printLegend(label,11,-7,legend,n)
        } else {
            printLegend(label,label.count == 1 ? 16 : 10,0,legend,n)
        }
    }

    private func printLegend(_ string:String,_ size:CGFloat,_ y:CGFloat,_ ink:NSColor,_ node:SCNNode) {
        let label = string as NSString
        let style:[NSAttributedString.Key:Any] = [
            .font:NSFont.systemFont(ofSize:size*4,weight:size<12 ? .semibold : .medium),
            .foregroundColor:ink]
        let bounds = label.size(withAttributes:style)
        let image = NSImage(size:bounds)
        image.lockFocus()
        label.draw(at:.zero,withAttributes:style)
        image.unlockFocus()
        let plane = SCNPlane(width:bounds.width/4,height:bounds.height/4)
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = image
        m.writesToDepthBuffer = false
        plane.firstMaterial = m
        let text = SCNNode(geometry:plane)
        text.position = SCNVector3(0,y,self.style.surface)
        text.castsShadow = false
        text.renderingOrder = 1
        node.addChildNode(text)
    }
}
