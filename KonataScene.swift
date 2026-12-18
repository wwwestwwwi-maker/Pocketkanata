import SceneKit
import UIKit
import simd

func v(_ x: Double, _ y: Double, _ z: Double) -> SCNVector3 {
    SCNVector3(Float(x), Float(y), Float(z))
}

enum EyeStyle: Hashable { case open, closed, happy }
enum MouthStyle: Hashable { case cat, happyOpen, flat, sad, eating, sleepy }
enum Mood: Equatable { case normal, sad, sleeping }

/// Procedural, toon-shaded chibi Konata built from SceneKit primitives.
/// If "Konata.usdz" is put into PocketKonata/Resources, it is loaded instead.
final class KonataScene: NSObject, ObservableObject {
    let scene = SCNScene()
    let root = SCNNode()
    let figure = SCNNode()
    let headPivot = SCNNode()
    let hairBack = SCNNode()
    let ahoge = SCNNode()
    let leftArm = SCNNode()
    let rightArm = SCNNode()
    let vSign = SCNNode()
    let eyeL = SCNNode()
    let eyeR = SCNNode()
    let mouth = SCNNode()
    let zzz = SCNNode()
    let ambientNode = SCNNode()
    let keyNode = SCNNode()
    let cameraNode = SCNNode()

    // materials
    let skinMat = SCNMaterial()
    let hairMat = SCNMaterial()
    let shirtMat = SCNMaterial()
    let collarMat = SCNMaterial()
    let cuffMat = SCNMaterial()
    let skirtMat = SCNMaterial()
    let sockMat = SCNMaterial()
    let shoeMat = SCNMaterial()
    let outlineMat = SCNMaterial()
    let accMat = SCNMaterial()
    let accMat2 = SCNMaterial()

    private var eyeImgs: [EyeStyle: [UIImage]] = [:]
    private var mouthImgs: [MouthStyle: UIImage] = [:]
    private var accessoryNodes: [String: SCNNode] = [:]
    private var baseEye: EyeStyle = .open
    private var baseMouth: MouthStyle = .cat
    private var tempActive = false
    private var exprToken = 0
    private var sleeping = false

    override init() {
        super.init()
        buildEnvironment()
        if !loadExternalModel() {
            buildCharacter()
        }
        startIdle()
        scheduleBlink()
    }

    // MARK: - Helpers

    private func style(_ m: SCNMaterial, _ color: UIColor, spec: CGFloat = 0.15) {
        m.diffuse.contents = color
        m.lightingModel = .blinn
        m.specular.contents = UIColor(white: spec, alpha: 1)
        m.shininess = 0.3
    }

    private func node(_ g: SCNGeometry, _ m: SCNMaterial, at p: SCNVector3) -> SCNNode {
        g.firstMaterial = m
        let n = SCNNode(geometry: g)
        n.position = p
        return n
    }

    /// Anime-style ink outline: inverted hull.
    private func outline(_ n: SCNNode, _ s: Float = 1.05) {
        guard let g = n.geometry?.copy() as? SCNGeometry else { return }
        g.materials = [outlineMat]
        let o = SCNNode(geometry: g)
        o.scale = SCNVector3(s, s, s)
        n.addChildNode(o)
    }

    private func spike(from base: SIMD3<Float>, dir: SIMD3<Float>, length: Float, radius: CGFloat) -> SCNNode {
        let d = simd_normalize(dir)
        let cone = SCNCone(topRadius: 0, bottomRadius: radius, height: CGFloat(length))
        cone.radialSegmentCount = 16
        cone.firstMaterial = hairMat
        let n = SCNNode(geometry: cone)
        n.simdPosition = base + d * (length / 2)
        n.simdOrientation = simd_quatf(from: SIMD3<Float>(0, 1, 0), to: d)
        outline(n, 1.1)
        return n
    }

    /// Point on the head sphere (radius 1.1) for normalized face coordinates.
    private func headSurface(_ nx: Double, _ ny: Double) -> SIMD3<Float> {
        let nz = max(0.0001, 1 - nx * nx - ny * ny).squareRoot()
        return SIMD3<Float>(Float(nx), Float(ny), Float(nz))
    }

    private func facePlane(width: CGFloat, height: CGFloat, image: UIImage?) -> SCNNode {
        let plane = SCNPlane(width: width, height: height)
        let m = SCNMaterial()
        m.diffuse.contents = image
        m.lightingModel = .constant
        m.isDoubleSided = false
        m.writesToDepthBuffer = false
        m.blendMode = .alpha
        plane.firstMaterial = m
        let n = SCNNode(geometry: plane)
        n.renderingOrder = 20
        return n
    }

    private func placeOnHead(_ n: SCNNode, nx: Double, ny: Double, off: Float = 0.015) {
        let dir = headSurface(nx, ny)
        n.simdPosition = dir * (1.1 + off)
        n.simdOrientation = simd_quatf(from: SIMD3<Float>(0, 0, 1), to: dir)
        headPivot.addChildNode(n)
    }

    // MARK: - Environment

    private func buildEnvironment() {
        scene.background.contents = UIColor.clear

        let amb = SCNLight()
        amb.type = .ambient
        amb.intensity = 650
        ambientNode.light = amb
        scene.rootNode.addChildNode(ambientNode)

        let k = SCNLight()
        k.type = .directional
        k.intensity = 900
        k.color = UIColor(red: 1, green: 0.97, blue: 0.93, alpha: 1)
        keyNode.light = k
        keyNode.eulerAngles = v(-0.5, 0.45, 0)
        scene.rootNode.addChildNode(keyNode)

        let rim = SCNNode()
        let rl = SCNLight()
        rl.type = .directional
        rl.intensity = 350
        rl.color = UIColor(red: 0.75, green: 0.82, blue: 1, alpha: 1)
        rim.light = rl
        rim.eulerAngles = v(-0.3, 3.5, 0)
        scene.rootNode.addChildNode(rim)

        let cam = SCNCamera()
        cam.fieldOfView = 32
        cam.zNear = 0.1
        cam.zFar = 100
        cameraNode.camera = cam
        cameraNode.position = v(0, 2.7, 11)
        let target = SCNNode()
        target.position = v(0, 2.3, 0)
        scene.rootNode.addChildNode(target)
        let look = SCNLookAtConstraint(target: target)
        look.isGimbalLockEnabled = true
        cameraNode.constraints = [look]
        scene.rootNode.addChildNode(cameraNode)

        let sp = SCNPlane(width: 3.6, height: 3.6)
        let sm = SCNMaterial()
        sm.diffuse.contents = Draw.shadow()
        sm.lightingModel = .constant
        sm.writesToDepthBuffer = false
        sp.firstMaterial = sm
        let shadow = SCNNode(geometry: sp)
        shadow.eulerAngles = v(-Double.pi / 2, 0, 0)
        shadow.position = v(0, 0.01, 0.1)
        scene.rootNode.addChildNode(shadow)

        scene.rootNode.addChildNode(root)
        root.addChildNode(figure)
    }

    // MARK: - Optional external model

    private func loadExternalModel() -> Bool {
        guard let url = Bundle.main.url(forResource: "Konata", withExtension: "usdz"),
              let s = try? SCNScene(url: url, options: nil) else { return false }
        let holder = SCNNode()
        for c in s.rootNode.childNodes { holder.addChildNode(c) }
        let (mn, mx) = holder.boundingBox
        let h = mx.y - mn.y
        let k: Float = h > 0 ? 4.6 / h : 1
        holder.scale = SCNVector3(k, k, k)
        holder.position = SCNVector3(0, -mn.y * k, 0)
        figure.addChildNode(holder)
        return true
    }

    // MARK: - Character

    private func buildCharacter() {
        style(skinMat, UIColor(red: 1.0, green: 0.86, blue: 0.74, alpha: 1), spec: 0.1)
        style(hairMat, UIColor(red: 0.36, green: 0.46, blue: 0.86, alpha: 1), spec: 0.35)
        style(shirtMat, UIColor(red: 0.98, green: 0.98, blue: 1.0, alpha: 1))
        style(collarMat, UIColor(red: 0.84, green: 0.33, blue: 0.45, alpha: 1))
        style(cuffMat, UIColor(red: 0.84, green: 0.33, blue: 0.45, alpha: 1))
        style(skirtMat, UIColor(red: 0.50, green: 0.22, blue: 0.30, alpha: 1))
        style(sockMat, UIColor(red: 0.16, green: 0.16, blue: 0.28, alpha: 1))
        style(shoeMat, UIColor(red: 0.35, green: 0.22, blue: 0.2, alpha: 1))
        style(accMat, UIColor(red: 1.0, green: 0.6, blue: 0.75, alpha: 1), spec: 0.3)
        style(accMat2, UIColor(red: 1.0, green: 0.85, blue: 0.25, alpha: 1), spec: 0.4)
        outlineMat.diffuse.contents = UIColor(red: 0.10, green: 0.09, blue: 0.24, alpha: 1)
        outlineMat.lightingModel = .constant
        outlineMat.cullMode = .front

        buildBody()
        buildHead()
        buildHair()
        buildFace()
        buildAccessories()
        buildZzz()
        applyOutfit("outfit_school")
        setMood(.normal)
    }

    private func buildBody() {
        // torso
        let torso = node(SCNCapsule(capRadius: 0.42, height: 1.15), shirtMat, at: v(0, 1.4, 0))
        outline(torso, 1.06)
        figure.addChildNode(torso)

        // sailor collar + ribbon
        let collar = node(SCNCylinder(radius: 0.52, height: 0.14), collarMat, at: v(0, 1.9, 0))
        outline(collar, 1.06)
        figure.addChildNode(collar)
        let stripe = node(SCNCylinder(radius: 0.525, height: 0.025), shirtMat, at: v(0, 1.85, 0))
        figure.addChildNode(stripe)
        let ribbon = node(SCNBox(width: 0.3, height: 0.2, length: 0.08, chamferRadius: 0.03), collarMat, at: v(0, 1.68, 0.44))
        outline(ribbon, 1.1)
        figure.addChildNode(ribbon)

        // skirt
        let skirt = node(SCNCone(topRadius: 0.44, bottomRadius: 0.7, height: 0.5), skirtMat, at: v(0, 1.12, 0))
        outline(skirt, 1.05)
        figure.addChildNode(skirt)

        // arms
        buildArm(leftArm, x: -0.52, side: -1)
        buildArm(rightArm, x: 0.52, side: 1)

        // V-sign fingers on the left hand
        vSign.position = v(0, -0.8, 0)
        for s in [-1.0, 1.0] {
            let f = node(SCNCapsule(capRadius: 0.05, height: 0.32), skinMat, at: v(s * 0.08, -0.12, 0))
            f.eulerAngles = v(0, 0, s * 0.28)
            outline(f, 1.15)
            vSign.addChildNode(f)
        }
        vSign.isHidden = true
        leftArm.addChildNode(vSign)

        // legs
        buildLeg(x: -0.22)
        buildLeg(x: 0.22)
    }

    private func buildArm(_ pivot: SCNNode, x: Double, side: Double) {
        pivot.position = v(x, 1.8, 0)
        pivot.eulerAngles = v(0, 0, 0.22 * side)
        let sleeve = node(SCNCapsule(capRadius: 0.15, height: 0.75), shirtMat, at: v(0, -0.3, 0))
        outline(sleeve, 1.08)
        let cuff = node(SCNCylinder(radius: 0.165, height: 0.12), cuffMat, at: v(0, -0.55, 0))
        outline(cuff, 1.08)
        let hand = node(SCNSphere(radius: 0.15), skinMat, at: v(0, -0.72, 0))
        outline(hand, 1.1)
        pivot.addChildNode(sleeve)
        pivot.addChildNode(cuff)
        pivot.addChildNode(hand)
        figure.addChildNode(pivot)
    }

    private func buildLeg(x: Double) {
        let pivot = SCNNode()
        pivot.position = v(x, 0.92, 0)
        let leg = node(SCNCapsule(capRadius: 0.13, height: 0.8), skinMat, at: v(0, -0.35, 0))
        let sock = node(SCNCylinder(radius: 0.14, height: 0.42), sockMat, at: v(0, -0.45, 0))
        outline(sock, 1.08)
        let shoe = node(SCNSphere(radius: 0.2), shoeMat, at: v(0, -0.76, 0.07))
        shoe.scale = v(1, 0.6, 1.5)
        outline(shoe, 1.08)
        pivot.addChildNode(leg)
        pivot.addChildNode(sock)
        pivot.addChildNode(shoe)
        figure.addChildNode(pivot)
    }

    private func buildHead() {
        headPivot.position = v(0, 2.95, 0)
        let sphere = SCNSphere(radius: 1.1)
        sphere.segmentCount = 64
        let head = node(sphere, skinMat, at: v(0, 0, 0))
        outline(head, 1.035)
        headPivot.addChildNode(head)
        figure.addChildNode(headPivot)
    }

    private func buildHair() {
        // hair cap: covers top/back/sides, leaves the face free
        let capGeo = SCNSphere(radius: 1.17)
        capGeo.segmentCount = 64
        let cap = node(capGeo, hairMat, at: v(0, 0.1, -0.12))
        outline(cap, 1.03)
        headPivot.addChildNode(cap)

        // long back hair (swings)
        hairBack.position = v(0, 0.5, -0.8)
        let sheet = node(SCNCone(topRadius: 1.0, bottomRadius: 0.15, height: 3.4), hairMat, at: v(0, -1.7, 0))
        sheet.scale = v(1, 1, 0.45)
        outline(sheet, 1.04)
        hairBack.addChildNode(sheet)
        headPivot.addChildNode(hairBack)

        // long side locks
        for s in [-1.0, 1.0] {
            let lock = node(SCNCone(topRadius: 0.38, bottomRadius: 0.05, height: 3.1), hairMat, at: v(s * 1.0, -0.95, -0.25))
            lock.eulerAngles = v(0, 0, s * 0.06)
            outline(lock, 1.07)
            headPivot.addChildNode(lock)
        }

        // side tufts (Konata's signature spikes)
        for s in [-1.0, 1.0] {
            let sf = Float(s)
            headPivot.addChildNode(spike(from: SIMD3<Float>(sf * 0.95, 0.5, -0.1), dir: SIMD3<Float>(sf * 1.0, -0.2, -0.3), length: 1.5, radius: 0.34))
            headPivot.addChildNode(spike(from: SIMD3<Float>(sf * 1.0, 0.0, -0.1), dir: SIMD3<Float>(sf * 1.0, -0.6, -0.2), length: 1.25, radius: 0.30))
        }

        // top spikes
        headPivot.addChildNode(spike(from: SIMD3<Float>(0.45, 1.0, -0.1), dir: SIMD3<Float>(0.5, 1, -0.1), length: 0.8, radius: 0.26))
        headPivot.addChildNode(spike(from: SIMD3<Float>(-0.45, 1.0, -0.1), dir: SIMD3<Float>(-0.5, 1, -0.1), length: 0.8, radius: 0.26))
        headPivot.addChildNode(spike(from: SIMD3<Float>(0, 1.1, -0.3), dir: SIMD3<Float>(0, 1, -0.4), length: 0.7, radius: 0.24))

        // bangs: (nx, ny, length, radius)
        let bangs: [(Double, Double, Float, CGFloat)] = [
            (-0.84, 0.28, 1.25, 0.20), (0.84, 0.28, 1.25, 0.20),
            (-0.52, 0.60, 0.55, 0.20), (0.52, 0.60, 0.55, 0.20),
            (-0.28, 0.66, 0.60, 0.19), (0.28, 0.66, 0.60, 0.19),
            (-0.10, 0.70, 0.85, 0.13), (0.10, 0.70, 0.85, 0.13)
        ]
        for (nx, ny, len, r) in bangs {
            let base = headSurface(nx, ny) * 1.12
            let dir = SIMD3<Float>(Float(nx) * 0.25, -1, 0.12)
            headPivot.addChildNode(spike(from: base, dir: dir, length: len, radius: r))
        }

        // ahoge (the loop on top)
        ahoge.position = v(0, 1.22, -0.05)
        let stem = node(SCNCylinder(radius: 0.05, height: 0.22), hairMat, at: v(0, 0.1, 0))
        let ring = node(SCNTorus(ringRadius: 0.3, pipeRadius: 0.055), hairMat, at: v(0, 0.5, 0))
        ring.eulerAngles = v(Double.pi / 2, 0, 0)
        ahoge.addChildNode(stem)
        ahoge.addChildNode(ring)
        headPivot.addChildNode(ahoge)
    }

    private func buildFace() {
        for st in [EyeStyle.open, .closed, .happy] {
            eyeImgs[st] = [Draw.eye(st, flip: false), Draw.eye(st, flip: true)]
        }
        for st in [MouthStyle.cat, .happyOpen, .flat, .sad, .eating, .sleepy] {
            mouthImgs[st] = Draw.mouth(st)
        }

        let l = facePlane(width: 0.62, height: 0.62, image: eyeImgs[.open]?[0])
        let r = facePlane(width: 0.62, height: 0.62, image: eyeImgs[.open]?[1])
        eyeL.geometry = l.geometry
        eyeR.geometry = r.geometry
        eyeL.renderingOrder = 20
        eyeR.renderingOrder = 20
        placeOnHead(eyeL, nx: -0.40, ny: -0.06)
        placeOnHead(eyeR, nx: 0.40, ny: -0.06)

        let m = facePlane(width: 0.36, height: 0.18, image: mouthImgs[.cat])
        mouth.geometry = m.geometry
        mouth.renderingOrder = 20
        placeOnHead(mouth, nx: 0, ny: -0.43)

        for s in [-1.0, 1.0] {
            let b = facePlane(width: 0.34, height: 0.34, image: Draw.blush())
            b.renderingOrder = 15
            placeOnHead(b, nx: s * 0.60, ny: -0.30, off: 0.01)
        }

        // beauty mark under her left eye
        let mole = facePlane(width: 0.07, height: 0.07, image: Draw.mole())
        placeOnHead(mole, nx: 0.63, ny: -0.20, off: 0.02)
    }

    private func buildAccessories() {
        // headphones
        let hp = SCNNode()
        for i in 0...14 {
            let a = Double(i) / 14.0 * Double.pi
            let b = node(SCNSphere(radius: 0.07), accMat, at: v(cos(a) * 1.28, sin(a) * 1.28, 0))
            hp.addChildNode(b)
        }
        for s in [-1.0, 1.0] {
            let cup = node(SCNCylinder(radius: 0.36, height: 0.24), accMat, at: v(s * 1.28, 0, 0))
            cup.eulerAngles = v(0, 0, Double.pi / 2)
            outline(cup, 1.08)
            hp.addChildNode(cup)
        }
        hp.isHidden = true
        headPivot.addChildNode(hp)
        accessoryNodes["acc_headphones"] = hp

        // cat ears
        let ears = SCNNode()
        for s in [-1.0, 1.0] {
            let e = node(SCNCone(topRadius: 0, bottomRadius: 0.32, height: 0.65), accMat, at: v(s * 0.6, 1.2, 0))
            e.eulerAngles = v(0, 0, -s * 0.3)
            outline(e, 1.1)
            ears.addChildNode(e)
        }
        ears.isHidden = true
        headPivot.addChildNode(ears)
        accessoryNodes["acc_catears"] = ears

        // star hairpin
        let starGeo = SCNShape(path: Draw.starPath(radius: 0.16), extrusionDepth: 0.06)
        starGeo.firstMaterial = accMat2
        let star = SCNNode(geometry: starGeo)
        star.simdPosition = headSurface(0.66, 0.62) * 1.17
        star.simdOrientation = simd_quatf(from: SIMD3<Float>(0, 0, 1), to: headSurface(0.66, 0.62))
        outline(star, 1.15)
        star.isHidden = true
        headPivot.addChildNode(star)
        accessoryNodes["acc_star"] = star

        // glasses
        let gl = SCNNode()
        for s in [-1.0, 1.0] {
            let ring = node(SCNTorus(ringRadius: 0.3, pipeRadius: 0.03), accMat2, at: v(s * 0.44, -0.07, 1.03))
            ring.eulerAngles = v(Double.pi / 2, 0, 0)
            gl.addChildNode(ring)
        }
        let bridge = node(SCNCylinder(radius: 0.02, height: 0.18), accMat2, at: v(0, -0.07, 1.07))
        bridge.eulerAngles = v(0, 0, Double.pi / 2)
        gl.addChildNode(bridge)
        gl.isHidden = true
        headPivot.addChildNode(gl)
        accessoryNodes["acc_glasses"] = gl
    }

    private func buildZzz() {
        zzz.position = v(0.9, 4.2, 0.6)
        zzz.isHidden = true
        root.addChildNode(zzz)
    }

    // MARK: - Outfits & accessories

    func applyOutfit(_ id: String) {
        func c(_ r: Double, _ g: Double, _ b: Double) -> UIColor {
            UIColor(red: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: 1)
        }
        switch id {
        case "outfit_sport":
            shirtMat.diffuse.contents = c(0.97, 0.97, 1)
            collarMat.diffuse.contents = c(0.2, 0.35, 0.85)
            cuffMat.diffuse.contents = c(0.2, 0.35, 0.85)
            skirtMat.diffuse.contents = c(0.15, 0.22, 0.55)
        case "outfit_pajama":
            shirtMat.diffuse.contents = c(0.78, 0.82, 1.0)
            collarMat.diffuse.contents = c(1.0, 0.9, 0.45)
            cuffMat.diffuse.contents = c(1.0, 0.9, 0.45)
            skirtMat.diffuse.contents = c(0.62, 0.66, 0.95)
        case "outfit_hoodie":
            shirtMat.diffuse.contents = c(0.55, 0.57, 0.62)
            collarMat.diffuse.contents = c(0.38, 0.39, 0.45)
            cuffMat.diffuse.contents = c(0.38, 0.39, 0.45)
            skirtMat.diffuse.contents = c(0.2, 0.2, 0.27)
        default:
            shirtMat.diffuse.contents = c(0.98, 0.98, 1)
            collarMat.diffuse.contents = c(0.84, 0.33, 0.45)
            cuffMat.diffuse.contents = c(0.84, 0.33, 0.45)
            skirtMat.diffuse.contents = c(0.50, 0.22, 0.30)
        }
    }

    func setAccessories(_ ids: Set<String>) {
        for (id, n) in accessoryNodes { n.isHidden = !ids.contains(id) }
    }

    // MARK: - Expressions

    private func applyExpression(eye: EyeStyle, mouth m: MouthStyle) {
        if let imgs = eyeImgs[eye], imgs.count == 2 {
            eyeL.geometry?.firstMaterial?.diffuse.contents = imgs[0]
            eyeR.geometry?.firstMaterial?.diffuse.contents = imgs[1]
        }
        mouth.geometry?.firstMaterial?.diffuse.contents = mouthImgs[m]
    }

    func setMood(_ mood: Mood) {
        switch mood {
        case .normal: baseEye = .open; baseMouth = .cat
        case .sad: baseEye = .open; baseMouth = .sad
        case .sleeping: baseEye = .closed; baseMouth = .sleepy
        }
        if !tempActive { applyExpression(eye: baseEye, mouth: baseMouth) }
    }

    private func flash(eye: EyeStyle, mouth m: MouthStyle, duration: TimeInterval) {
        exprToken += 1
        let t = exprToken
        tempActive = true
        applyExpression(eye: eye, mouth: m)
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            guard let self = self, self.exprToken == t else { return }
            self.tempActive = false
            self.applyExpression(eye: self.baseEye, mouth: self.baseMouth)
        }
    }

    private func scheduleBlink() {
        DispatchQueue.main.asyncAfter(deadline: .now() + Double.random(in: 2.0...5.0)) { [weak self] in
            guard let self = self else { return }
            if !self.sleeping && !self.tempActive && self.baseEye == .open {
                self.applyExpression(eye: .closed, mouth: self.baseMouth)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) { [weak self] in
                    guard let self = self, !self.tempActive else { return }
                    self.applyExpression(eye: self.baseEye, mouth: self.baseMouth)
                }
            }
            self.scheduleBlink()
        }
    }

    // MARK: - Idle animations

    private func startHeadIdle() {
        let a = SCNAction.rotateTo(x: 0, y: 0.08, z: 0.05, duration: 1.5)
        a.timingMode = .easeInEaseOut
        let b = SCNAction.rotateTo(x: 0.03, y: -0.08, z: -0.05, duration: 1.5)
        b.timingMode = .easeInEaseOut
        headPivot.runAction(.repeatForever(.sequence([a, b])), forKey: "headIdle")
    }

    private func startIdle() {
        let up = SCNAction.moveBy(x: 0, y: 0.06, z: 0, duration: 0.9)
        up.timingMode = .easeInEaseOut
        figure.runAction(.repeatForever(.sequence([up, up.reversed()])), forKey: "bob")

        startHeadIdle()

        let h1 = SCNAction.rotateTo(x: 0.05, y: 0, z: 0, duration: 1.8)
        h1.timingMode = .easeInEaseOut
        let h2 = SCNAction.rotateTo(x: -0.04, y: 0, z: 0, duration: 1.8)
        h2.timingMode = .easeInEaseOut
        hairBack.runAction(.repeatForever(.sequence([h1, h2])))

        let a1 = SCNAction.rotateTo(x: 0, y: 0, z: 0.16, duration: 1.1)
        a1.timingMode = .easeInEaseOut
        let a2 = SCNAction.rotateTo(x: 0, y: 0, z: -0.16, duration: 1.1)
        a2.timingMode = .easeInEaseOut
        ahoge.runAction(.repeatForever(.sequence([a1, a2])))
    }

    // MARK: - Interactions

    func isPartOfCharacter(_ n: SCNNode) -> Bool {
        var cur: SCNNode? = n
        while let c = cur {
            if c === root { return true }
            cur = c.parent
        }
        return false
    }

    func tap() {
        flash(eye: .happy, mouth: .happyOpen, duration: 0.9)
        // Always start the bounce from the neutral position. Repeated taps used
        // to interrupt moveBy actions halfway through and accumulate vertical offset.
        root.removeAction(forKey: "tap")
        root.position = SCNVector3(root.position.x, 0, root.position.z)
        let up = SCNAction.moveTo(y: 0.42, duration: 0.16)
        up.timingMode = .easeOut
        let down = SCNAction.moveTo(y: 0, duration: 0.19)
        down.timingMode = .easeIn
        let s1 = SCNAction.scale(to: 1.07, duration: 0.17)
        let s2 = SCNAction.scale(to: 0.94, duration: 0.1)
        let s3 = SCNAction.scale(to: 1.0, duration: 0.12)
        root.runAction(.sequence([.group([up, s1]), down, s2, s3]), forKey: "tap")
        wiggle()
        if !sleeping { vPose(hold: 0.8) }
    }

    private func wiggle() {
        let a = SCNAction.rotateBy(x: 0, y: 0, z: 0.07, duration: 0.07)
        figure.runAction(.sequence([a, a.reversed(), a.reversed(), a]), forKey: "wiggle")
    }

    func vPose(hold: TimeInterval = 1.2) {
        vSign.isHidden = false
        let up = SCNAction.rotateTo(x: -2.6, y: 0, z: -0.1, duration: 0.2)
        up.timingMode = .easeOut
        let down = SCNAction.rotateTo(x: 0, y: 0, z: -0.22, duration: 0.25)
        down.timingMode = .easeIn
        leftArm.runAction(.sequence([up, .wait(duration: hold), down, .run { [weak self] _ in
            self?.vSign.isHidden = true
        }]), forKey: "arm")
    }

    func celebrate() {
        flash(eye: .happy, mouth: .happyOpen, duration: 2.0)
        vPose(hold: 1.6)
        let up = SCNAction.moveBy(x: 0, y: 0.45, z: 0, duration: 0.2)
        up.timingMode = .easeOut
        let down = SCNAction.moveBy(x: 0, y: -0.45, z: 0, duration: 0.22)
        down.timingMode = .easeIn
        root.runAction(.repeat(.sequence([up, down]), count: 3), forKey: "celebrate")
    }

    func eat(emoji: String) {
        let plane = SCNPlane(width: 0.75, height: 0.75)
        let m = SCNMaterial()
        m.diffuse.contents = Draw.emoji(emoji)
        m.lightingModel = .constant
        m.isDoubleSided = true
        plane.firstMaterial = m
        let food = SCNNode(geometry: plane)
        food.position = v(1.6, 4.6, 1.4)
        food.constraints = [SCNBillboardConstraint()]
        root.addChildNode(food)

        let fly = SCNAction.move(to: v(0, 2.55, 1.35), duration: 0.55)
        fly.timingMode = .easeIn
        food.runAction(.sequence([fly, .scale(to: 0.1, duration: 0.15), .removeFromParentNode()]))

        flash(eye: .open, mouth: .eating, duration: 0.6)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in
            self?.chew(times: 6)
        }
    }

    private func chew(times: Int) {
        guard times > 0 else {
            flash(eye: .happy, mouth: .happyOpen, duration: 1.4)
            vPose(hold: 0.6)
            return
        }
        let open = times % 2 == 0
        flash(eye: .happy, mouth: open ? .eating : .flat, duration: 0.3)
        let nod = SCNAction.rotateTo(x: open ? 0.1 : 0.0, y: 0, z: 0, duration: 0.2)
        headPivot.runAction(nod)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.27) { [weak self] in
            self?.chew(times: times - 1)
        }
    }

    func wash() {
        flash(eye: .closed, mouth: .happyOpen, duration: 3.2)
        let emitter = SCNNode()
        emitter.position = v(0, 2.2, 0.3)
        let ps = SCNParticleSystem()
        ps.particleImage = Draw.bubble()
        ps.birthRate = 70
        ps.particleLifeSpan = 1.6
        ps.particleLifeSpanVariation = 0.6
        ps.particleSize = 0.22
        ps.particleSizeVariation = 0.12
        ps.emitterShape = SCNSphere(radius: 1.5)
        ps.birthLocation = .volume
        ps.particleVelocity = 0.8
        ps.particleVelocityVariation = 0.5
        ps.spreadingAngle = 180
        ps.acceleration = SCNVector3(0, 0.4, 0)
        ps.blendMode = .alpha
        ps.loops = false
        ps.emissionDuration = 3
        emitter.addParticleSystem(ps)
        root.addChildNode(emitter)
        emitter.runAction(.sequence([.wait(duration: 5), .removeFromParentNode()]))

        let a = SCNAction.rotateBy(x: 0, y: 0, z: 0.09, duration: 0.12)
        figure.runAction(.repeat(.sequence([a, a.reversed(), a.reversed(), a]), count: 6), forKey: "wash")
        leftArm.runAction(.sequence([
            .rotateTo(x: -1.2, y: 0, z: -0.5, duration: 0.2),
            .wait(duration: 2.6),
            .rotateTo(x: 0, y: 0, z: -0.22, duration: 0.25)
        ]), forKey: "arm")
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.3) { [weak self] in
            self?.vPose(hold: 0.8)
        }
    }

    // MARK: - Sleep

    func setSleeping(_ on: Bool) {
        sleeping = on
        SCNTransaction.begin()
        SCNTransaction.animationDuration = 1.0
        ambientNode.light?.intensity = on ? 260 : 650
        keyNode.light?.intensity = on ? 350 : 900
        SCNTransaction.commit()

        if on {
            headPivot.removeAction(forKey: "headIdle")
            headPivot.runAction(.rotateTo(x: 0.32, y: 0, z: 0.14, duration: 0.8))
            startZzz()
        } else {
            headPivot.runAction(.sequence([.rotateTo(x: 0, y: 0, z: 0, duration: 0.5),
                                           .run { [weak self] _ in self?.startHeadIdle() }]))
            stopZzz()
            vPose(hold: 0.5)
        }
    }

    private func startZzz() {
        zzz.childNodes.forEach { $0.removeFromParentNode() }
        zzz.isHidden = false
        let sizes: [CGFloat] = [0.55, 0.75, 1.0]
        for (i, size) in sizes.enumerated() {
            let plane = SCNPlane(width: size, height: size)
            let m = SCNMaterial()
            m.diffuse.contents = Draw.letter("Z", color: UIColor(red: 0.45, green: 0.55, blue: 1.0, alpha: 1))
            m.lightingModel = .constant
            m.isDoubleSided = true
            plane.firstMaterial = m
            let z = SCNNode(geometry: plane)
            z.constraints = [SCNBillboardConstraint()]
            z.opacity = 0
            let start = v(0, 0, 0)
            z.position = start
            let rise = SCNAction.group([
                .moveBy(x: 0.5, y: 1.1, z: 0, duration: 2.4),
                .sequence([.fadeIn(duration: 0.4), .wait(duration: 1.4), .fadeOut(duration: 0.6)])
            ])
            let reset = SCNAction.run { n in n.position = start }
            z.runAction(.sequence([.wait(duration: Double(i) * 0.8),
                                   .repeatForever(.sequence([rise, reset]))]), forKey: "zzz")
            zzz.addChildNode(z)
        }
    }

    private func stopZzz() {
        zzz.childNodes.forEach { $0.removeFromParentNode() }
        zzz.isHidden = true
    }

    // MARK: - Camera gestures

    func spin(by angle: Float) {
        root.removeAction(forKey: "unspin")
        root.eulerAngles.y = max(-1.3, min(1.3, angle))
    }

    func resetSpin() {
        let back = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.5)
        back.timingMode = .easeInEaseOut
        root.runAction(back, forKey: "unspin")
    }
}
