import SceneKit
import SwiftUI
import UIKit
import Metal

enum PropKind: String, CaseIterable {
    case onigiri, cornet, ramune, donut, pizza, cake
    case broccoli, bomb, star, coin, basket, blob, hole

    static func forItem(_ id: String) -> PropKind {
        switch id {
        case "food_cornet": return .cornet
        case "food_ramune": return .ramune
        case "food_pizza": return .pizza
        case "food_cake": return .cake
        case "food_donut": return .donut
        default: return .onigiri
        }
    }

    static let goodFoods: [PropKind] = [.onigiri, .cornet, .pizza, .cake, .donut, .ramune]
}

enum Props3D {
    static func mat(_ r: Double, _ g: Double, _ b: Double, spec: CGFloat = 0.25, alpha: CGFloat = 1) -> SCNMaterial {
        let m = SCNMaterial()
        m.diffuse.contents = UIColor(red: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: alpha)
        m.lightingModel = .blinn
        m.specular.contents = UIColor(white: spec, alpha: 1)
        m.shininess = 0.5
        if alpha < 1 { m.isDoubleSided = true; m.transparency = alpha }
        return m
    }

    @discardableResult
    static func part(_ parent: SCNNode, _ g: SCNGeometry, _ m: SCNMaterial,
                     _ x: Double, _ y: Double, _ z: Double) -> SCNNode {
        g.firstMaterial = m
        let n = SCNNode(geometry: g)
        n.position = v(x, y, z)
        parent.addChildNode(n)
        return n
    }

    static func centered(_ n: SCNNode) {
        let (mn, mx) = n.boundingBox
        n.pivot = SCNMatrix4MakeTranslation((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, (mn.z + mx.z) / 2)
    }

    static func make(_ kind: PropKind) -> SCNNode {
        let root = SCNNode()
        switch kind {
        case .onigiri:
            let tri = UIBezierPath()
            tri.move(to: CGPoint(x: 0, y: 0.5))
            tri.addLine(to: CGPoint(x: -0.5, y: -0.4))
            tri.addLine(to: CGPoint(x: 0.5, y: -0.4))
            tri.close()
            let g = SCNShape(path: tri, extrusionDepth: 0.55)
            g.chamferRadius = 0.1
            let rice = part(root, g, mat(0.98, 0.98, 0.96, spec: 0.35), 0, 0, 0)
            centered(rice)
            part(root, SCNBox(width: 1.06, height: 0.30, length: 0.60, chamferRadius: 0.03),
                 mat(0.08, 0.16, 0.12), 0, -0.22, 0)
            root.eulerAngles = v(0.25, 0.5, 0)

        case .cornet:
            let body = SCNCone(topRadius: 0.06, bottomRadius: 0.42, height: 1.0)
            part(root, body, mat(0.86, 0.58, 0.28), 0, 0, 0)
            let choc = mat(0.32, 0.17, 0.10, spec: 0.4)
            for i in 0..<4 {
                let y = -0.35 + Double(i) * 0.22
                let r = 0.42 - (0.42 - 0.06) * ((y + 0.5) / 1.0) + 0.012
                part(root, SCNTorus(ringRadius: CGFloat(r), pipeRadius: 0.05), choc, 0, y, 0)
            }
            part(root, SCNSphere(radius: 0.08), choc, 0, 0.52, 0)
            root.eulerAngles = v(0, 0, -0.9)

        case .ramune:
            let glass = mat(0.55, 0.85, 1.0, spec: 0.8, alpha: 0.8)
            part(root, SCNCylinder(radius: 0.3, height: 0.8), glass, 0, -0.1, 0)
            part(root, SCNCylinder(radius: 0.14, height: 0.32), glass, 0, 0.46, 0)
            part(root, SCNCylinder(radius: 0.17, height: 0.08), mat(0.2, 0.55, 0.95), 0, 0.66, 0)
            part(root, SCNCylinder(radius: 0.305, height: 0.28), mat(1, 1, 1), 0, -0.1, 0)
            part(root, SCNSphere(radius: 0.09), mat(0.9, 1, 1, spec: 0.9), 0, 0.3, 0)
            root.eulerAngles = v(0, 0, 0.3)

        case .donut:
            part(root, SCNTorus(ringRadius: 0.38, pipeRadius: 0.2), mat(0.90, 0.64, 0.34), 0, 0, 0)
            let glaze = part(root, SCNTorus(ringRadius: 0.38, pipeRadius: 0.205), mat(1.0, 0.55, 0.75, spec: 0.5), 0, 0.05, 0)
            glaze.scale = v(1, 0.7, 1)
            let colors: [(Double, Double, Double)] = [(1, 1, 1), (0.4, 0.8, 1), (1, 0.9, 0.3), (0.5, 1, 0.6)]
            for i in 0..<10 {
                let a = Double(i) / 10.0 * Double.pi * 2
                let s = part(root, SCNCapsule(capRadius: 0.018, height: 0.1),
                             mat(colors[i % 4].0, colors[i % 4].1, colors[i % 4].2),
                             cos(a) * 0.38, 0.17, sin(a) * 0.38)
                s.eulerAngles = v(0.4, a, 0.8)
            }
            root.eulerAngles = v(1.0, 0, 0)

        case .pizza:
            let p = UIBezierPath()
            p.move(to: CGPoint(x: 0, y: -0.7))
            p.addLine(to: CGPoint(x: -0.42, y: 0.5))
            p.addQuadCurve(to: CGPoint(x: 0.42, y: 0.5), controlPoint: CGPoint(x: 0, y: 0.7))
            p.close()
            let g = SCNShape(path: p, extrusionDepth: 0.12)
            g.chamferRadius = 0.04
            let slice = part(root, g, mat(1.0, 0.80, 0.30), 0, 0, 0)
            centered(slice)
            let crust = part(root, SCNCapsule(capRadius: 0.1, height: 0.9), mat(0.85, 0.6, 0.3), 0, 0.57, 0)
            crust.eulerAngles = v(0, 0, Double.pi / 2)
            let pep = mat(0.8, 0.18, 0.15)
            for (x, y) in [(-0.12, 0.2), (0.14, -0.05), (0.0, 0.38), (-0.03, -0.3)] {
                let c = part(root, SCNCylinder(radius: 0.085, height: 0.03), pep, x, y, 0.075)
                c.eulerAngles = v(Double.pi / 2, 0, 0)
            }
            root.eulerAngles = v(-0.5, 0.3, 0)

        case .cake:
            part(root, SCNCylinder(radius: 0.55, height: 0.35), mat(1.0, 0.88, 0.72), 0, -0.1, 0)
            part(root, SCNCylinder(radius: 0.57, height: 0.1), mat(1.0, 0.95, 0.97), 0, 0.12, 0)
            part(root, SCNCylinder(radius: 0.56, height: 0.07), mat(1.0, 0.6, 0.75), 0, -0.08, 0)
            for i in 0..<8 {
                let a = Double(i) / 8.0 * Double.pi * 2
                part(root, SCNSphere(radius: 0.07), mat(1, 1, 1), cos(a) * 0.5, 0.2, sin(a) * 0.5)
            }
            part(root, SCNSphere(radius: 0.14), mat(0.9, 0.12, 0.2, spec: 0.6), 0, 0.28, 0)
            part(root, SCNCone(topRadius: 0, bottomRadius: 0.05, height: 0.1), mat(0.2, 0.7, 0.3), 0, 0.42, 0)
            root.eulerAngles = v(0.5, 0, 0)

        case .broccoli:
            part(root, SCNCylinder(radius: 0.13, height: 0.5), mat(0.6, 0.82, 0.4), 0, -0.25, 0)
            let g = mat(0.14, 0.55, 0.2)
            for (x, y, z, r) in [(0.0, 0.15, 0.0, 0.3), (-0.25, 0.0, 0.05, 0.22), (0.25, 0.0, -0.05, 0.22),
                                 (0.0, 0.0, 0.22, 0.2), (0.0, 0.02, -0.22, 0.2)] {
                part(root, SCNSphere(radius: CGFloat(r)), g, x, y, z)
            }

        case .bomb:
            part(root, SCNSphere(radius: 0.45), mat(0.1, 0.1, 0.14, spec: 0.7), 0, 0, 0)
            part(root, SCNCylinder(radius: 0.12, height: 0.12), mat(0.45, 0.45, 0.5), 0, 0.46, 0)
            let fuse = part(root, SCNCylinder(radius: 0.02, height: 0.25), mat(0.5, 0.35, 0.2), 0.08, 0.64, 0)
            fuse.eulerAngles = v(0, 0, -0.5)
            let spark = part(root, SCNSphere(radius: 0.07), mat(1, 0.7, 0.1), 0.17, 0.76, 0)
            spark.geometry?.firstMaterial?.emission.contents = UIColor(red: 1, green: 0.6, blue: 0.1, alpha: 1)

        case .star:
            let g = SCNShape(path: Draw.starPath(radius: 0.5), extrusionDepth: 0.2)
            g.chamferRadius = 0.06
            let m = mat(1.0, 0.82, 0.2, spec: 0.7)
            m.emission.contents = UIColor(red: 0.4, green: 0.28, blue: 0.0, alpha: 1)
            let s = part(root, g, m, 0, 0, 0)
            centered(s)

        case .coin:
            let c = part(root, SCNCylinder(radius: 0.4, height: 0.08), mat(1, 0.8, 0.2, spec: 0.8), 0, 0, 0)
            c.eulerAngles = v(Double.pi / 2, 0, 0)

        case .basket:
            let wicker = mat(0.78, 0.52, 0.28)
            part(root, SCNTube(innerRadius: 0.5, outerRadius: 0.58, height: 0.55), wicker, 0, 0, 0)
            part(root, SCNCylinder(radius: 0.55, height: 0.06), wicker, 0, -0.26, 0)
            part(root, SCNTorus(ringRadius: 0.55, pipeRadius: 0.05), mat(0.62, 0.38, 0.2), 0, 0.28, 0)

        case .blob:
            let body = part(root, SCNSphere(radius: 0.5), mat(1.0, 0.95, 0.97, spec: 0.5), 0, 0, 0)
            body.scale = v(1, 0.85, 1)
            for s in [-1.0, 1.0] {
                part(root, SCNSphere(radius: 0.06), mat(0.15, 0.1, 0.2), s * 0.18, 0.05, 0.43)
                let b = part(root, SCNSphere(radius: 0.07), mat(1, 0.65, 0.75, spec: 0), s * 0.3, -0.07, 0.39)
                b.scale = v(1, 0.6, 0.4)
                let ear = part(root, SCNCone(topRadius: 0, bottomRadius: 0.12, height: 0.22), mat(1, 0.85, 0.92), s * 0.28, 0.42, 0)
                ear.eulerAngles = v(0, 0, -s * 0.3)
            }
            part(root, SCNSphere(radius: 0.03), mat(0.9, 0.4, 0.5), 0, -0.07, 0.48)

        case .hole:
            part(root, SCNCylinder(radius: 0.6, height: 0.05), mat(0.22, 0.12, 0.14, spec: 0), 0, 0, 0)
            part(root, SCNTorus(ringRadius: 0.62, pipeRadius: 0.09), mat(0.6, 0.38, 0.28), 0, 0.02, 0)
        }
        return root
    }
}

// MARK: - Icon snapshots

final class IconCache {
    static let shared = IconCache()
    private var cache: [PropKind: UIImage] = [:]
    static let background = UIColor(red: 1.0, green: 0.94, blue: 0.97, alpha: 1)

    func image(_ kind: PropKind) -> UIImage? {
        if let c = cache[kind] { return c }
        guard let device = MTLCreateSystemDefaultDevice() else { return nil }
        let renderer = SCNRenderer(device: device, options: nil)
        let scene = SCNScene()
        scene.background.contents = IconCache.background

        let node = Props3D.make(kind)
        scene.rootNode.addChildNode(node)

        let amb = SCNNode()
        amb.light = SCNLight()
        amb.light?.type = .ambient
        amb.light?.intensity = 700
        scene.rootNode.addChildNode(amb)
        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = 900
        key.eulerAngles = v(-0.6, 0.5, 0)
        scene.rootNode.addChildNode(key)

        let cam = SCNNode()
        cam.camera = SCNCamera()
        cam.camera?.fieldOfView = 38
        cam.position = v(0, 0.35, 3.0)
        cam.eulerAngles = v(-0.1, 0, 0)
        scene.rootNode.addChildNode(cam)

        renderer.scene = scene
        renderer.pointOfView = cam
        let img = renderer.snapshot(atTime: 0, with: CGSize(width: 256, height: 256), antialiasingMode: .multisampling4X)
        cache[kind] = img
        return img
    }
}

struct PropIcon: View {
    let kind: PropKind
    var size: CGFloat = 64
    @State private var img: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.26, style: .continuous)
                .fill(Color(IconCache.background))
            if let img = img {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.26, style: .continuous))
            } else {
                Image(systemName: "fork.knife")
                    .font(.system(size: size * 0.4, weight: .bold))
                    .foregroundColor(Color.pink.opacity(0.6))
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            if img == nil { img = IconCache.shared.image(kind) }
        }
    }
}
