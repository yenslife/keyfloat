import SceneKit

enum KeyboardStyle: Int, CaseIterable {
    case kick, air, mac
    var surface:CGFloat {
        switch self { case .kick: return 33.8; case .air: return 8.75; case .mac: return 3.25 }
    }
    var bottom:CGFloat {
        switch self { case .kick: return 6; case .air: return 9; case .mac: return 13.8 }
    }
}

extension KeyboardModel {
    func airCase() {
        box(base,1003,396,31,13,0x17181a,0,0,-15)
        let bezel = box(base,1008,400,16,8,0x3d3e42,0,0,-4)
        bezel.geometry?.firstMaterial?.specular.contents = NSColor(white:0.42,alpha:1)
        box(base,965,365,7,3,0x101114,0,-4,1)
        for side:CGFloat in [-1,1] {
            for i in 0..<10 {
                let light = box(base,4,4,1,0.4,0x3adfff,side*491,122+CGFloat(i)*5,5)
                light.geometry?.firstMaterial?.emission.contents = tint(0x338bcb)
            }
        }
        cylinder(24,7,0x161719,450,146,8)
        cylinder(19,33,0xd94928,450,146,28)
        cylinder(18,1,0xff7044,450,146,45)
        box(base,27,2,1,0.4,0x7c251c,450,146,46).eulerAngles.z = .pi/4
    }

    func macCase() {
        let metal = box(base,955,407,24,11,0xb6bac2,0,-4,0)
        metal.geometry?.firstMaterial?.specular.contents = NSColor(white:0.48,alpha:1)
        box(base,906,366,3,1.5,0x15161a,0,-4,11)
    }

    func accent(_ key:Key,_ node:SCNNode) {
        let mac = style == .mac
        let disc = SCNCylinder(radius:mac ? 17 : 14,height:0.5)
        disc.firstMaterial = material(mac ? 0x101114 : key.code == 53 ? 0x30ac94 : 0xd8a020)
        let inset = SCNNode(geometry:disc)
        inset.eulerAngles.x = .pi/2
        inset.position.z = style.surface
        node.addChildNode(inset)
        if mac {
            let ring = SCNTorus(ringRadius:17,pipeRadius:0.9)
            ring.firstMaterial = material(0x696c71)
            inset.addChildNode(SCNNode(geometry:ring))
        }
    }
}
