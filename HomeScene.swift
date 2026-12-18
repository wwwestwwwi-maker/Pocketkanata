import SceneKit
import SwiftUI
import UIKit

enum Place { case living, kitchen, bedroom }

final class HomeScene: NSObject, ObservableObject {
    let scene = SCNScene()
    let cameraNode = SCNNode()
    let character = Character3D()
    private(set) var place: Place = .living

    private let ambientNode = SCNNode()
    private let keyNode = SCNNode()
    private let lampNode = SCNNode()
    private let zzz = SCNNode()
    private let wallMat = Props3D.mat(1, 0.88, 0.93, spec: 0)
    private let floorMat = Props3D.mat(0.9, 0.72, 0.55, spec: 0.1)
    private let rugMat = Props3D.mat(1, 0.65, 0.8, spec: 0)
    private let skyMat = SCNMaterial()
    private var mealToken = 0

    override init() {
        super.init()
        scene.background.contents = UIColor(red: 1, green: 0.9, blue: 0.95, alpha: 1)
        buildLights()
        let cam = SCNCamera()
        cam.projectionDirection = .horizontal
        cam.zNear = 0.1
        cam.zFar = 200
        cameraNode.camera = cam
        scene.rootNode.addChildNode(cameraNode)

        scene.rootNode.addChildNode(buildLiving())
        scene.rootNode.addChildNode(buildKitchen())
        scene.rootNode.addChildNode(buildBedroom())
        scene.rootNode.addChildNode(character.root)
        zzz.isHidden = true
        scene.rootNode.addChildNode(zzz)
        setTheme("bg_pink")
        setPlace(.living)
    }

    // MARK: Lights

    private func buildLights() {
        let amb = SCNLight()
        amb.type = .ambient
        amb.intensity = 700
        ambientNode.light = amb
        scene.rootNode.addChildNode(ambientNode)

        let k = SCNLight()
        k.type = .directional
        k.intensity = 850
        k.color = UIColor(red: 1, green: 0.97, blue: 0.93, alpha: 1)
        keyNode.light = k
        keyNode.eulerAngles = v(-0.5, 0.35, 0)
        scene.rootNode.addChildNode(keyNode)

        let rim = SCNNode()
        let rl = SCNLight()
        rl.type = .directional
        rl.intensity = 300
        rl.color = UIColor(red: 0.8, green: 0.85, blue: 1, alpha: 1)
        rim.light = rl
        rim.eulerAngles = v(-0.3, 3.5, 0)
        scene.rootNode.addChildNode(rim)

        let l = SCNLight()
        l.type = .omni
        l.intensity = 0
        l.color = UIColor(red: 1, green: 0.8, blue: 0.5, alpha: 1)
        l.attenuationEndDistance = 12
        lampNode.light = l
        lampNode.position = v(84, 4, 3)
        scene.rootNode.addChildNode(lampNode)
    }

    // MARK: Set pieces

    @discardableResult
    private func box(_ p: SCNNode, _ w: Double, _ h: Double, _ l: Double, _ m: SCNMaterial,
                     _ x: Double, _ y: Double, _ z: Double, ch: Double = 0.04) -> SCNNode {
        Props3D.part(p, SCNBox(width: CGFloat(w), height: CGFloat(h), length: CGFloat(l), chamferRadius: CGFloat(ch)), m, x, y, z)
    }

    private func room(_ ox: Double, wall: SCNMaterial, floor: SCNMaterial) -> SCNNode {
        let n = SCNNode()
        n.position = v(ox, 0, 0)
        box(n, 40, 16, 0.4, wall, 0, 7, -3, ch: 0)
        box(n, 40, 0.5, 30, floor, 0, -0.25, 8, ch: 0)
        box(n, 40, 0.5, 0.3, Props3D.mat(1, 1, 1, spec: 0), 0, 0.25, -2.75, ch: 0.05)
        return n
    }

    private func window(_ parent: SCNNode, x: Double, y: Double, sky: SCNMaterial) {
        box(parent, 3.4, 3.4, 0.2, Props3D.mat(1, 1, 1, spec: 0.1), x, y, -2.7, ch: 0.08)
        let glass = SCNPlane(width: 2.9, height: 2.9)
        glass.firstMaterial = sky
        let gn = SCNNode(geometry: glass)
        gn.position = v(x, y, -2.58)
        parent.addChildNode(gn)
        box(parent, 0.12, 2.9, 0.1, Props3D.mat(1, 1, 1, spec: 0), x, y, -2.5, ch: 0)
        box(parent, 2.9, 0.12, 0.1, Props3D.mat(1, 1, 1, spec: 0), x, y, -2.5, ch: 0)
    }

    private func plant(_ parent: SCNNode, x: Double, z: Double) {
        Props3D.part(parent, SCNCylinder(radius: 0.45, height: 0.7), Props3D.mat(0.85, 0.5, 0.4), x, 0.35, z)
        let leaf = Props3D.mat(0.3, 0.7, 0.4)
        for (dx, dy, dz, r) in [(0.0, 1.2, 0.0, 0.55), (-0.35, 1.0, 0.1, 0.4), (0.35, 1.05, -0.1, 0.42)] {
            Props3D.part(parent, SCNSphere(radius: CGFloat(r)), leaf, x + dx, dy, z + dz)
        }
    }

    private func buildLiving() -> SCNNode {
        let n = room(0, wall: wallMat, floor: floorMat)
        skyMat.diffuse.contents = UIColor(red: 0.7, green: 0.88, blue: 1, alpha: 1)
        skyMat.lightingModel = .constant
        window(n, x: -3.6, y: 4.6, sky: skyMat)
        // picture frames
        box(n, 1.5, 1.9, 0.1, Props3D.mat(1, 1, 1), 3.6, 4.8, -2.7)
        box(n, 1.3, 1.7, 0.1, Props3D.mat(0.75, 0.65, 0.95, spec: 0), 3.6, 4.8, -2.62)
        Props3D.part(n, SCNCylinder(radius: 2.7, height: 0.06), rugMat, 0, 0.03, 0.8)
        plant(n, x: 4.0, z: -1.6)
        // bean bag
        let bean = Props3D.part(n, SCNSphere(radius: 0.9), Props3D.mat(0.65, 0.55, 0.95), -3.6, 0.6, 0.0)
        bean.scale = v(1, 0.7, 1)
        // star pillow
        let pillow = Props3D.part(n, SCNBox(width: 0.8, height: 0.8, length: 0.3, chamferRadius: 0.15), Props3D.mat(1, 0.85, 0.3), 3.3, 0.5, 0.1)
        pillow.eulerAngles = v(-0.3, 0.4, 0.3)
        // low shelf with toys
        box(n, 2.6, 1.2, 0.8, Props3D.mat(1, 1, 1), 4.0, 0.6, -2.0)
        let toy = Props3D.make(.blob)
        toy.scale = v(0.6, 0.6, 0.6)
        toy.position = v(3.6, 1.5, -2.0)
        n.addChildNode(toy)
        return n
    }

    private func buildKitchen() -> SCNNode {
        let n = room(40, wall: Props3D.mat(1, 0.95, 0.78, spec: 0),
                     floor: Props3D.mat(0.95, 0.9, 0.85, spec: 0.1))
        let wood = Props3D.mat(0.72, 0.5, 0.32)
        // table
        box(n, 5.4, 0.2, 2.2, wood, 0, 1.45, 1.6, ch: 0.06)
        for (x, z) in [(-2.4, 0.7), (2.4, 0.7), (-2.4, 2.5), (2.4, 2.5)] {
            box(n, 0.25, 1.4, 0.25, wood, x, 0.7, z)
        }
        box(n, 5.0, 0.02, 1.8, Props3D.mat(1, 0.85, 0.9, spec: 0), 0, 1.56, 1.6, ch: 0)
        // chair behind her
        box(n, 1.8, 0.2, 1.6, Props3D.mat(0.9, 0.45, 0.55), 0, 0.95, -0.2, ch: 0.06)
        box(n, 1.8, 1.4, 0.2, Props3D.mat(0.9, 0.45, 0.55), 0, 1.6, -1.0, ch: 0.06)
        // plate and cup
        Props3D.part(n, SCNCylinder(radius: 0.95, height: 0.07), Props3D.mat(1, 1, 1, spec: 0.5), 0, 1.62, 1.65)
        Props3D.part(n, SCNTorus(ringRadius: 0.9, pipeRadius: 0.04), Props3D.mat(0.95, 0.55, 0.7), 0, 1.66, 1.65)
        Props3D.part(n, SCNCylinder(radius: 0.28, height: 0.5), Props3D.mat(0.5, 0.75, 1.0), -2.0, 1.85, 1.4)
        // fridge
        box(n, 2.2, 5.2, 1.4, Props3D.mat(0.9, 0.95, 1.0, spec: 0.5), 4.5, 2.6, -1.6, ch: 0.1)
        box(n, 0.1, 1.2, 0.1, Props3D.mat(0.6, 0.6, 0.65), 3.5, 3.2, -0.85)
        // hanging shelf
        box(n, 3.4, 0.15, 0.7, wood, -3.2, 4.2, -2.4)
        Props3D.part(n, SCNCylinder(radius: 0.3, height: 0.4), Props3D.mat(1, 0.5, 0.55), -4.0, 4.5, -2.4)
        Props3D.part(n, SCNCylinder(radius: 0.3, height: 0.4), Props3D.mat(0.5, 0.8, 0.9), -3.0, 4.5, -2.4)
        let sky = SCNMaterial()
        sky.diffuse.contents = UIColor(red: 0.75, green: 0.92, blue: 1, alpha: 1)
        sky.lightingModel = .constant
        window(n, x: 0, y: 5.2, sky: sky)
        return n
    }

    private func buildBedroom() -> SCNNode {
        let n = room(80, wall: Props3D.mat(0.62, 0.58, 0.88, spec: 0),
                     floor: Props3D.mat(0.5, 0.4, 0.55, spec: 0.1))
        let frame = Props3D.mat(0.75, 0.55, 0.45)
        box(n, 6.4, 0.7, 3.4, frame, 0, 0.35, 0.2, ch: 0.08)
        box(n, 0.4, 2.6, 3.4, frame, -3.0, 1.3, 0.2, ch: 0.08)
        box(n, 6.0, 0.5, 3.0, Props3D.mat(1, 0.97, 0.97, spec: 0.1), 0, 0.95, 0.2, ch: 0.2)
        box(n, 2.2, 0.55, 1.6, Props3D.mat(1, 0.85, 0.92, spec: 0.1), -1.5, 1.35, 0.2, ch: 0.25)
        box(n, 3.4, 1.0, 3.2, Props3D.mat(0.55, 0.7, 1.0, spec: 0.05), 1.8, 1.55, 0.7, ch: 0.35)
        // night stand + lamp
        box(n, 1.4, 1.3, 1.2, frame, 4.4, 0.65, -1.2, ch: 0.06)
        Props3D.part(n, SCNCylinder(radius: 0.1, height: 0.7), Props3D.mat(1, 1, 1), 4.4, 1.65, -1.2)
        let bulb = Props3D.part(n, SCNSphere(radius: 0.38), Props3D.mat(1, 0.9, 0.6), 4.4, 2.2, -1.2)
        bulb.geometry?.firstMaterial?.emission.contents = UIColor(red: 1, green: 0.8, blue: 0.4, alpha: 1)
        // moon window
        let sky = SCNMaterial()
        sky.diffuse.contents = UIColor(red: 0.08, green: 0.1, blue: 0.3, alpha: 1)
        sky.lightingModel = .constant
        window(n, x: -2.0, y: 5.0, sky: sky)
        let moon = Props3D.part(n, SCNSphere(radius: 0.35), Props3D.mat(1, 0.95, 0.7), -1.4, 5.3, -2.5)
        moon.geometry?.firstMaterial?.emission.contents = UIColor(red: 1, green: 0.95, blue: 0.7, alpha: 1)
        // stars on the wall
        for (x, y) in [(2.0, 5.5), (3.5, 4.4), (4.8, 5.8), (1.2, 3.8)] {
            let s = Props3D.make(.star)
            s.scale = v(0.35, 0.35, 0.35)
            s.position = v(x, y, -2.5)
            n.addChildNode(s)
        }
        return n
    }

    // MARK: Themes

    func setTheme(_ id: String) {
        func c(_ r: Double, _ g: Double, _ b: Double) -> UIColor {
            UIColor(red: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: 1)
        }
        switch id {
        case "bg_mint":
            wallMat.diffuse.contents = c(0.82, 0.95, 0.88); floorMat.diffuse.contents = c(0.82, 0.68, 0.5)
            rugMat.diffuse.contents = c(0.55, 0.82, 0.78); skyMat.diffuse.contents = c(0.75, 0.92, 1)
        case "bg_sunset":
            wallMat.diffuse.contents = c(1.0, 0.78, 0.65); floorMat.diffuse.contents = c(0.7, 0.5, 0.4)
            rugMat.diffuse.contents = c(0.95, 0.5, 0.45); skyMat.diffuse.contents = c(1.0, 0.62, 0.4)
        case "bg_night":
            wallMat.diffuse.contents = c(0.35, 0.38, 0.68); floorMat.diffuse.contents = c(0.35, 0.28, 0.4)
            rugMat.diffuse.contents = c(0.5, 0.4, 0.8); skyMat.diffuse.contents = c(0.1, 0.12, 0.32)
        default:
            wallMat.diffuse.contents = c(1.0, 0.88, 0.93); floorMat.diffuse.contents = c(0.9, 0.72, 0.55)
            rugMat.diffuse.contents = c(1.0, 0.65, 0.8); skyMat.diffuse.contents = c(0.7, 0.88, 1)
        }
    }

    // MARK: Places

    private func configCamera(_ p: Place) {
        let ox: Double
        let halfW: Double
        let ty: Double
        switch p {
        case .living: ox = 0; halfW = 2.4; ty = 2.0
        case .kitchen: ox = 40; halfW = 3.0; ty = 2.3
        case .bedroom: ox = 80; halfW = 3.8; ty = 2.0
        }
        cameraNode.camera?.fieldOfView = CGFloat(2 * atan(halfW / 12) * 180 / Double.pi)
        cameraNode.position = v(ox, ty + 1.0, 12)
        cameraNode.eulerAngles = v(-atan(1.0 / 12.0), 0, 0)
    }

    func setPlace(_ p: Place) {
        place = p
        configCamera(p)
        let c = character
        c.root.removeAllActions()
        switch p {
        case .living:
            c.root.position = v(0, 0, 0)
            c.root.eulerAngles = v(0, 0, 0)
            c.setLying(false)
            c.setSitting(false)
        case .kitchen:
            c.root.position = v(40, 0, 0)
            c.root.eulerAngles = v(0, 0, 0)
            c.setLying(false)
            c.setSitting(true)
        case .bedroom:
            c.root.position = v(82.2, 1.55, 0.2)
            c.root.eulerAngles = v(0, 0, Double.pi / 2)
            c.setSitting(false)
            c.setLying(true)
        }
    }

    // MARK: Actions

    func setSleeping(_ on: Bool) {
        character.setSleeping(on)
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 1.0
        ambientNode.light?.intensity = on ? 300 : 700
        keyNode.light?.intensity = on ? 350 : 850
        lampNode.light?.intensity = on ? 450 : 0
        SCNTransaction.commit()
        if on { startZzz() } else { stopZzz() }
    }

    private func startZzz() {
        zzz.childNodes.forEach { $0.removeFromParentNode() }
        zzz.isHidden = false
        zzz.position = v(78.4, 3.9, 1.2)
        for (i, size) in [CGFloat(0.6), 0.85, 1.1].enumerated() {
            let plane = SCNPlane(width: size, height: size)
            let m = SCNMaterial()
            m.diffuse.contents = Draw.letter("Z", color: UIColor(red: 0.95, green: 0.9, blue: 1, alpha: 1))
            m.lightingModel = .constant
            m.isDoubleSided = true
            plane.firstMaterial = m
            let z = SCNNode(geometry: plane)
            z.constraints = [SCNBillboardConstraint()]
            z.opacity = 0
            let start = v(0, 0, 0)
            let rise = SCNAction.group([
                .moveBy(x: 0.5, y: 1.1, z: 0, duration: 2.4),
                .sequence([.fadeIn(duration: 0.4), .wait(duration: 1.4), .fadeOut(duration: 0.6)])
            ])
            let reset = SCNAction.run { n in n.position = start }
            z.runAction(.sequence([.wait(duration: Double(i) * 0.8),
                                   .repeatForever(.sequence([rise, reset]))]))
            zzz.addChildNode(z)
        }
    }

    private func stopZzz() {
        zzz.childNodes.forEach { $0.removeFromParentNode() }
        zzz.isHidden = true
    }

    /// Meal at the table; calls `done` when she has finished eating.
    func beginMeal(_ kind: PropKind, done: @escaping () -> Void) {
        mealToken += 1
        let token = mealToken
        let food = Props3D.make(kind)
        let plate = v(40, 2.05, 1.65)
        food.position = plate
        food.scale = v(0.95, 0.95, 0.95)
        scene.rootNode.addChildNode(food)
        food.runAction(.repeatForever(.rotateBy(x: 0, y: 1, z: 0, duration: 4)), forKey: "spin")
        character.flash(eye: .happy, mouth: .happyOpen, duration: 1.0)
        bite(food: food, plate: plate, n: 1, token: token, done: done)
    }

    private func bite(food: SCNNode, plate: SCNVector3, n: Int, token: Int, done: @escaping () -> Void) {
        guard token == mealToken else { food.removeFromParentNode(); return }
        let mouthPos = character.mouthWorldPosition
        let target = SCNVector3(mouthPos.x, mouthPos.y - 0.05, mouthPos.z + 0.5)
        let toMouth = SCNAction.move(to: target, duration: 0.55)
        toMouth.timingMode = .easeInEaseOut
        food.runAction(toMouth)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self = self, token == self.mealToken else { food.removeFromParentNode(); return }
            let last = n >= 3
            food.runAction(.scale(to: last ? 0.01 : CGFloat(0.95 - 0.28 * Double(n)), duration: 0.15))
            self.character.chew(times: 4) {
                if last {
                    food.removeFromParentNode()
                    self.character.celebrate()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { done() }
                } else {
                    let back = SCNAction.move(to: plate, duration: 0.45)
                    back.timingMode = .easeInEaseOut
                    food.runAction(back)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        self.bite(food: food, plate: plate, n: n + 1, token: token, done: done)
                    }
                }
            }
        }
    }
}

// MARK: - SwiftUI wrapper

struct HomeSceneView: UIViewRepresentable {
    let home: HomeScene
    let onTap: () -> Void

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = home.scene
        view.pointOfView = home.cameraNode
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.preferredFramesPerSecond = 60
        view.isPlaying = true
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:))))
        view.addGestureRecognizer(UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.panned(_:))))
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.onTap = onTap
    }

    func makeCoordinator() -> Coordinator { Coordinator(home: home, onTap: onTap) }

    final class Coordinator: NSObject {
        let home: HomeScene
        var onTap: () -> Void

        init(home: HomeScene, onTap: @escaping () -> Void) {
            self.home = home
            self.onTap = onTap
        }

        @objc func tapped(_ g: UITapGestureRecognizer) {
            guard let view = g.view as? SCNView else { return }
            let hits = view.hitTest(g.location(in: view), options: nil)
            if hits.contains(where: { home.character.isPart($0.node) }) { onTap() }
        }

        @objc func panned(_ g: UIPanGestureRecognizer) {
            guard home.place != .bedroom else { return }
            let t = g.translation(in: g.view)
            switch g.state {
            case .changed: home.character.setSpin(Float(t.x) * 0.012)
            case .ended, .cancelled, .failed: home.character.resetSpin()
            default: break
            }
        }
    }
}
