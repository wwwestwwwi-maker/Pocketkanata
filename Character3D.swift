import SceneKit
import UIKit
import simd

func v(_ x: Double, _ y: Double, _ z: Double) -> SCNVector3 {
    SCNVector3(Float(x), Float(y), Float(z))
}

enum EyeStyle: Hashable { case open, closed, happy }
enum MouthStyle: Hashable { case cat, happyOpen, flat, sad, eating, sleepy }
enum Mood: Equatable { case normal, sad, sleeping }

/// "Yumi": an original toon-shaded chibi girl built from SceneKit geometry.
/// Hierarchy: root(placement) > spin > jump > seat > breath > parts.
/// All motion uses ABSOLUTE actions so repeated taps can never make her drift away.
final class Character3D: NSObject {
    let root = SCNNode()
    let spin = SCNNode()
    let jump = SCNNode()
    let seat = SCNNode()
    let breath = SCNNode()
    let headPivot = SCNNode()
    let tailL = SCNNode()
    let tailR = SCNNode()
    let leftArm = SCNNode()
    let rightArm = SCNNode()
    let leftLeg = SCNNode()
    let rightLeg = SCNNode()
    let vSign = SCNNode()
    let eyeL = SCNNode()
    let eyeR = SCNNode()
    let mouth = SCNNode()
    let shadow = SCNNode()
    let obi = SCNNode()

    let skinMat = SCNMaterial()
    let hairMat = SCNMaterial()
    let tieMat = SCNMaterial()
    let shirtMat = SCNMaterial()
    let collarMat = SCNMaterial()
    let cuffMat = SCNMaterial()
    let skirtMat = SCNMaterial()
    let sockMat = SCNMaterial()
    let shoeMat = SCNMaterial()
    let ribbonMat = SCNMaterial()
    let outlineMat = SCNMaterial()
    let accPink = SCNMaterial()
    let accGold = SCNMaterial()
    let accDark = SCNMaterial()
    let accRed = SCNMaterial()

    private var eyeImgs: [EyeStyle: [UIImage]] = [:]
    private var mouthImgs: [MouthStyle: UIImage] = [:]
    private var accessoryNodes: [String: SCNNode] = [:]
    private var baseEye: EyeStyle = .open
    private var baseMouth: MouthStyle = .cat
    private var tempActive = false
    private var exprToken = 0
    private(set) var sleeping = false
    private var lying = false

    override init() {
        super.init()
        root.addChildNode(spin)
        spin.addChildNode(jump)
        jump.addChildNode(seat)
        seat.addChildNode(breath)
        build()
        startIdle()
        scheduleBlink()
    }

    // MARK: - Helpers

    private func style(_ m: SCNMaterial, _ r: Double, _ g: Double, _ b: Double, spec: CGFloat = 0.15) {
        m.diffuse.contents = UIColor(red: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: 1)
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

    private func outline(_ n: SCNNode, _ s: Float = 1.05) {
        guard let g = n.geometry?.copy() as? SCNGeometry else { return }
        g.materials = [outlineMat]
        let o = SCNNode(geometry: g)
        o.scale = SCNVector3(s, s, s)
        n.addChildNode(o)
    }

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

    func isPart(_ n: SCNNode) -> Bool {
        var cur: SCNNode? = n
        while let c = cur {
            if c === root { return true }
            cur = c.parent
        }
        return false
    }

    var mouthWorldPosition: SCNVector3 { mouth.worldPosition }

    // MARK: - Build

    private func build() {
        style(skinMat, 1.0, 0.86, 0.75, spec: 0.1)
        style(hairMat, 0.72, 0.62, 0.96, spec: 0.4)
        style(tieMat, 1.0, 0.42, 0.62, spec: 0.3)
        style(shirtMat, 0.22, 0.27, 0.52)
        style(collarMat, 1, 1, 1)
        style(cuffMat, 1, 1, 1)
        style(skirtMat, 0.45, 0.52, 0.72)
        style(sockMat, 1, 1, 1)
        style(shoeMat, 0.35, 0.22, 0.2)
        style(ribbonMat, 0.9, 0.2, 0.3, spec: 0.3)
        style(accPink, 1.0, 0.6, 0.75, spec: 0.3)
        style(accGold, 1.0, 0.82, 0.25, spec: 0.5)
        style(accDark, 0.28, 0.16, 0.42, spec: 0.2)
        style(accRed, 0.9, 0.25, 0.3, spec: 0.3)
        outlineMat.diffuse.contents = UIColor(red: 0.20, green: 0.12, blue: 0.34, alpha: 1)
        outlineMat.lightingModel = .constant
        outlineMat.cullMode = .front

        buildShadow()
        buildBody()
        buildHead()
        buildHair()
        buildFace()
        buildAccessories()
        applyOutfit("outfit_school")
        setMood(.normal)
    }

    private func buildShadow() {
        let sp = SCNPlane(width: 3.4, height: 3.4)
        let sm = SCNMaterial()
        sm.diffuse.contents = Draw.shadow()
        sm.lightingModel = .constant
        sm.writesToDepthBuffer = false
        sp.firstMaterial = sm
        shadow.geometry = sp
        shadow.eulerAngles = v(-Double.pi / 2, 0, 0)
        shadow.position = v(0, 0.015, 0.1)
        root.addChildNode(shadow)
    }

    private func buildBody() {
        let torso = node(SCNCapsule(capRadius: 0.42, height: 1.15), shirtMat, at: v(0, 1.4, 0))
        outline(torso, 1.06)
        breath.addChildNode(torso)

        let collar = node(SCNCylinder(radius: 0.52, height: 0.14), collarMat, at: v(0, 1.9, 0))
        outline(collar, 1.06)
        breath.addChildNode(collar)
        let ribbon = node(SCNBox(width: 0.3, height: 0.2, length: 0.08, chamferRadius: 0.03), ribbonMat, at: v(0, 1.68, 0.44))
        outline(ribbon, 1.1)
        breath.addChildNode(ribbon)

        let skirt = node(SCNCone(topRadius: 0.44, bottomRadius: 0.7, height: 0.5), skirtMat, at: v(0, 1.12, 0))
        outline(skirt, 1.05)
        breath.addChildNode(skirt)

        let obiGeo = SCNCylinder(radius: 0.46, height: 0.24)
        obiGeo.firstMaterial = accPink
        obi.geometry = obiGeo
        obi.position = v(0, 1.2, 0)
        obi.isHidden = true
        breath.addChildNode(obi)

        buildArm(leftArm, x: -0.52, side: -1)
        buildArm(rightArm, x: 0.52, side: 1)

        vSign.position = v(0, -0.8, 0)
        for s in [-1.0, 1.0] {
            let f = node(SCNCapsule(capRadius: 0.05, height: 0.32), skinMat, at: v(s * 0.08, -0.12, 0))
            f.eulerAngles = v(0, 0, s * 0.28)
            outline(f, 1.15)
            vSign.addChildNode(f)
        }
        vSign.isHidden = true
        leftArm.addChildNode(vSign)

        buildLeg(leftLeg, x: -0.22)
        buildLeg(rightLeg, x: 0.22)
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
        breath.addChildNode(pivot)
    }

    private func buildLeg(_ pivot: SCNNode, x: Double) {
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
        breath.addChildNode(pivot)
    }

    private func buildHead() {
        headPivot.position = v(0, 2.95, 0)
        let sphere = SCNSphere(radius: 1.1)
        sphere.segmentCount = 64
        let head = node(sphere, skinMat, at: v(0, 0, 0))
        outline(head, 1.035)
        headPivot.addChildNode(head)
        breath.addChildNode(headPivot)
    }

    // MARK: Hair (custom mesh with a real zig-zag fringe)

    private func smooth(_ e0: Float, _ e1: Float, _ x: Float) -> Float {
        let t = min(1, max(0, (x - e0) / (e1 - e0)))
        return t * t * (3 - 2 * t)
    }

    /// Lower edge (polar angle from the top) of the hair cap for a given azimuth |a| (0 = front).
    private func hairEdge(_ a: Float) -> Float {
        let deg = Float.pi / 180
        let period: Float = 0.30
        let u = a.truncatingRemainder(dividingBy: period) / period
        let tri = 1 - abs(2 * u - 1)
        var front = (60 + 17 * tri) * deg
        front += 30 * deg * smooth(0.85, 1.25, a)
        let back: Float = 120 * deg
        return front + (back - front) * smooth(1.3, 1.9, a)
    }

    private func hairCapGeometry() -> SCNGeometry {
        let R: Float = 1.18
        let center = SIMD3<Float>(0, 0.08, 0)
        let rings = 28
        let segs = 96
        var verts: [SCNVector3] = []
        var norms: [SCNVector3] = []
        var idx: [Int32] = []
        for j in 0...segs {
            let theta = Float(j) / Float(segs) * 2 * Float.pi
            var a = theta
            if a > Float.pi { a = 2 * Float.pi - a }
            let pm = hairEdge(a)
            for i in 0...rings {
                let phi = pm * Float(i) / Float(rings)
                let n = SIMD3<Float>(sin(phi) * sin(theta), cos(phi), sin(phi) * cos(theta))
                let p = center + n * R
                verts.append(SCNVector3(p.x, p.y, p.z))
                norms.append(SCNVector3(n.x, n.y, n.z))
            }
        }
        for j in 0..<segs {
            for i in 0..<rings {
                let a = Int32(j * (rings + 1) + i)
                let b = a + 1
                let c = Int32((j + 1) * (rings + 1) + i)
                let d = c + 1
                idx += [a, b, c, b, d, c]
            }
        }
        let g = SCNGeometry(sources: [SCNGeometrySource(vertices: verts), SCNGeometrySource(normals: norms)],
                            elements: [SCNGeometryElement(indices: idx, primitiveType: .triangles)])
        g.firstMaterial = hairMat
        return g
    }

    private func buildHair() {
        let cap = SCNNode(geometry: hairCapGeometry())
        outline(cap, 1.025)
        headPivot.addChildNode(cap)

        // back hair sheet
        let sheet = node(SCNCone(topRadius: 1.0, bottomRadius: 0.55, height: 2.0), hairMat, at: v(0, -0.7, -0.7))
        sheet.scale = v(1, 1, 0.5)
        outline(sheet, 1.04)
        headPivot.addChildNode(sheet)

        // twin tails (swing from the tie)
        for (pivot, s) in [(tailL, -1.0), (tailR, 1.0)] {
            pivot.position = v(s * 1.02, 0.55, -0.25)
            pivot.eulerAngles = v(0, 0, s * 0.22)
            let tail = node(SCNCone(topRadius: 0.36, bottomRadius: 0.05, height: 2.9), hairMat, at: v(0, -1.45, 0))
            tail.scale = v(1, 1, 0.85)
            outline(tail, 1.06)
            pivot.addChildNode(tail)
            let tie = node(SCNSphere(radius: 0.25), tieMat, at: v(0, 0, 0))
            outline(tie, 1.1)
            pivot.addChildNode(tie)
            headPivot.addChildNode(pivot)
        }
    }

    // MARK: Face

    private func buildFace() {
        for st in [EyeStyle.open, .closed, .happy] {
            eyeImgs[st] = [Draw.eye(st, flip: false), Draw.eye(st, flip: true)]
        }
        for st in [MouthStyle.cat, .happyOpen, .flat, .sad, .eating, .sleepy] {
            mouthImgs[st] = Draw.mouth(st)
        }

        let l = facePlane(width: 0.70, height: 0.70, image: eyeImgs[.open]?[0])
        let r = facePlane(width: 0.70, height: 0.70, image: eyeImgs[.open]?[1])
        eyeL.geometry = l.geometry
        eyeR.geometry = r.geometry
        eyeL.renderingOrder = 20
        eyeR.renderingOrder = 20
        placeOnHead(eyeL, nx: -0.42, ny: -0.10)
        placeOnHead(eyeR, nx: 0.42, ny: -0.10)

        let m = facePlane(width: 0.36, height: 0.18, image: mouthImgs[.cat])
        mouth.geometry = m.geometry
        mouth.renderingOrder = 20
        placeOnHead(mouth, nx: 0, ny: -0.48)

        for s in [-1.0, 1.0] {
            let b = facePlane(width: 0.36, height: 0.36, image: Draw.blush())
            b.renderingOrder = 15
            placeOnHead(b, nx: s * 0.62, ny: -0.34, off: 0.01)
        }
    }

    // MARK: Accessories

    private func buildAccessories() {
        // headphones
        let hp = SCNNode()
        for i in 0...14 {
            let a = Double(i) / 14.0 * Double.pi
            hp.addChildNode(node(SCNSphere(radius: 0.07), accPink, at: v(cos(a) * 1.28, sin(a) * 1.28, 0)))
        }
        for s in [-1.0, 1.0] {
            let cup = node(SCNCylinder(radius: 0.36, height: 0.24), accPink, at: v(s * 1.28, 0, 0))
            cup.eulerAngles = v(0, 0, Double.pi / 2)
            outline(cup, 1.08)
            hp.addChildNode(cup)
        }
        register("acc_headphones", hp, on: headPivot)

        // cat ears
        let ears = SCNNode()
        for s in [-1.0, 1.0] {
            let e = node(SCNCone(topRadius: 0, bottomRadius: 0.3, height: 0.62), accPink, at: v(s * 0.62, 1.2, 0.05))
            e.eulerAngles = v(0, 0, -s * 0.3)
            outline(e, 1.1)
            ears.addChildNode(e)
        }
        register("acc_catears", ears, on: headPivot)

        // star pin
        let starGeo = SCNShape(path: Draw.starPath(radius: 0.17), extrusionDepth: 0.06)
        starGeo.firstMaterial = accGold
        let star = SCNNode(geometry: starGeo)
        star.simdPosition = headSurface(0.7, 0.55) * 1.2
        star.simdOrientation = simd_quatf(from: SIMD3<Float>(0, 0, 1), to: headSurface(0.7, 0.55))
        outline(star, 1.15)
        register("acc_star", star, on: headPivot)

        // glasses
        let gl = SCNNode()
        for s in [-1.0, 1.0] {
            let ring = node(SCNTorus(ringRadius: 0.33, pipeRadius: 0.03), accDark, at: v(s * 0.46, -0.11, 1.06))
            ring.eulerAngles = v(Double.pi / 2, 0, 0)
            gl.addChildNode(ring)
        }
        let bridge = node(SCNCylinder(radius: 0.02, height: 0.16), accDark, at: v(0, -0.08, 1.08))
        bridge.eulerAngles = v(0, 0, Double.pi / 2)
        gl.addChildNode(bridge)
        register("acc_glasses", gl, on: headPivot)

        // bow
        let bow = SCNNode()
        for s in [-1.0, 1.0] {
            let w = node(SCNCone(topRadius: 0, bottomRadius: 0.2, height: 0.42), accRed, at: v(s * 0.22, 0, 0))
            w.eulerAngles = v(0, 0, s * Double.pi / 2)
            outline(w, 1.1)
            bow.addChildNode(w)
        }
        bow.addChildNode(node(SCNSphere(radius: 0.1), accRed, at: v(0, 0, 0.03)))
        bow.position = v(0.7, 0.95, 0.55)
        bow.eulerAngles = v(-0.4, 0.5, -0.3)
        register("acc_bow", bow, on: headPivot)

        // crown
        let crown = SCNNode()
        crown.addChildNode(node(SCNCylinder(radius: 0.52, height: 0.16), accGold, at: v(0, 0, 0)))
        for i in 0..<6 {
            let a = Double(i) / 6.0 * Double.pi * 2
            crown.addChildNode(node(SCNCone(topRadius: 0, bottomRadius: 0.1, height: 0.3), accGold,
                                    at: v(cos(a) * 0.46, 0.2, sin(a) * 0.46)))
        }
        crown.position = v(0, 1.3, 0.05)
        register("acc_crown", crown, on: headPivot)

        // witch hat
        let hat = SCNNode()
        hat.addChildNode(node(SCNCylinder(radius: 1.1, height: 0.07), accDark, at: v(0, 0, 0)))
        hat.addChildNode(node(SCNCone(topRadius: 0.05, bottomRadius: 0.6, height: 1.2), accDark, at: v(0, 0.62, 0)))
        hat.addChildNode(node(SCNCylinder(radius: 0.61, height: 0.14), accGold, at: v(0, 0.18, 0)))
        hat.position = v(0, 1.12, 0.05)
        hat.eulerAngles = v(-0.12, 0, 0.1)
        register("acc_witchhat", hat, on: headPivot)

        // flower
        let flower = SCNNode()
        for i in 0..<5 {
            let a = Double(i) / 5.0 * Double.pi * 2
            flower.addChildNode(node(SCNSphere(radius: 0.11), accPink, at: v(cos(a) * 0.14, sin(a) * 0.14, 0)))
        }
        flower.addChildNode(node(SCNSphere(radius: 0.09), accGold, at: v(0, 0, 0.04)))
        let fDir = headSurface(-0.72, 0.5)
        flower.simdPosition = fDir * 1.2
        flower.simdOrientation = simd_quatf(from: SIMD3<Float>(0, 0, 1), to: fDir)
        register("acc_flower", flower, on: headPivot)

        // scarf
        let scarf = SCNNode()
        scarf.addChildNode(node(SCNTorus(ringRadius: 0.5, pipeRadius: 0.17), accRed, at: v(0, 1.86, 0)))
        let tail = node(SCNBox(width: 0.22, height: 0.75, length: 0.1, chamferRadius: 0.04), accRed, at: v(0.25, 1.42, 0.5))
        tail.eulerAngles = v(0, 0, 0.1)
        scarf.addChildNode(tail)
        register("acc_scarf", scarf, on: breath)

        // backpack
        let bp = SCNNode()
        bp.addChildNode(node(SCNBox(width: 0.8, height: 1.0, length: 0.4, chamferRadius: 0.12), accPink, at: v(0, 1.4, -0.62)))
        bp.addChildNode(node(SCNBox(width: 0.5, height: 0.4, length: 0.1, chamferRadius: 0.05), accGold, at: v(0, 1.3, -0.84)))
        register("acc_backpack", bp, on: breath)
    }

    private func register(_ id: String, _ n: SCNNode, on parent: SCNNode) {
        n.isHidden = true
        parent.addChildNode(n)
        accessoryNodes[id] = n
    }

    func setAccessories(_ ids: Set<String>) {
        for (id, n) in accessoryNodes { n.isHidden = !ids.contains(id) }
    }

    // MARK: Outfits

    func applyOutfit(_ id: String) {
        func set(_ m: SCNMaterial, _ r: Double, _ g: Double, _ b: Double) {
            m.diffuse.contents = UIColor(red: CGFloat(r), green: CGFloat(g), blue: CGFloat(b), alpha: 1)
        }
        obi.isHidden = true
        switch id {
        case "outfit_sport":
            set(shirtMat, 0.2, 0.75, 0.75); set(collarMat, 1, 1, 1); set(cuffMat, 1, 1, 1)
            set(skirtMat, 0.15, 0.22, 0.5); set(ribbonMat, 1, 0.85, 0.2); set(sockMat, 1, 1, 1)
        case "outfit_sailor":
            set(shirtMat, 1, 1, 1); set(collarMat, 0.45, 0.7, 0.95); set(cuffMat, 0.45, 0.7, 0.95)
            set(skirtMat, 0.3, 0.5, 0.85); set(ribbonMat, 1, 0.4, 0.5); set(sockMat, 1, 1, 1)
        case "outfit_pajama":
            set(shirtMat, 1, 0.8, 0.9); set(collarMat, 1, 1, 1); set(cuffMat, 1, 1, 1)
            set(skirtMat, 0.85, 0.75, 1.0); set(ribbonMat, 0.6, 0.5, 0.95); set(sockMat, 1, 0.9, 0.95)
        case "outfit_hoodie":
            set(shirtMat, 0.55, 0.5, 0.72); set(collarMat, 0.4, 0.35, 0.58); set(cuffMat, 0.4, 0.35, 0.58)
            set(skirtMat, 0.22, 0.2, 0.3); set(ribbonMat, 0.4, 0.35, 0.58); set(sockMat, 0.9, 0.9, 0.95)
        case "outfit_dress":
            set(shirtMat, 1.0, 0.85, 0.45); set(collarMat, 1, 1, 1); set(cuffMat, 1, 1, 1)
            set(skirtMat, 1.0, 0.85, 0.45); set(ribbonMat, 1, 0.45, 0.6); set(sockMat, 1, 1, 1)
        case "outfit_yukata":
            set(shirtMat, 0.35, 0.5, 0.82); set(collarMat, 0.95, 0.95, 1); set(cuffMat, 0.35, 0.5, 0.82)
            set(skirtMat, 0.35, 0.5, 0.82); set(ribbonMat, 1, 0.5, 0.7); set(sockMat, 1, 1, 1)
            obi.isHidden = false
        case "outfit_witch":
            set(shirtMat, 0.28, 0.16, 0.45); set(collarMat, 1, 0.65, 0.2); set(cuffMat, 1, 0.65, 0.2)
            set(skirtMat, 0.35, 0.2, 0.55); set(ribbonMat, 1, 0.65, 0.2); set(sockMat, 0.3, 0.2, 0.4)
        default:
            set(shirtMat, 0.22, 0.27, 0.52); set(collarMat, 1, 1, 1); set(cuffMat, 1, 1, 1)
            set(skirtMat, 0.45, 0.52, 0.72); set(ribbonMat, 0.9, 0.2, 0.3); set(sockMat, 1, 1, 1)
        }
    }

    // MARK: Expressions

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

    func flash(eye: EyeStyle, mouth m: MouthStyle, duration: TimeInterval) {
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

    // MARK: Idle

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
        breath.runAction(.repeatForever(.sequence([up, up.reversed()])), forKey: "breath")
        startHeadIdle()
        for (pivot, s) in [(tailL, -1.0), (tailR, 1.0)] {
            let a = SCNAction.rotateTo(x: 0, y: 0, z: s * 0.22 + 0.07, duration: 1.4)
            a.timingMode = .easeInEaseOut
            let b = SCNAction.rotateTo(x: 0, y: 0, z: s * 0.22 - 0.07, duration: 1.4)
            b.timingMode = .easeInEaseOut
            pivot.runAction(.repeatForever(.sequence([a, b])))
        }
    }

    // MARK: Poses

    func setSitting(_ on: Bool) {
        let t = 0.3
        let legX: CGFloat = on ? -1.5 : 0
        leftLeg.runAction(.rotateTo(x: legX, y: 0, z: 0, duration: t))
        rightLeg.runAction(.rotateTo(x: legX, y: 0, z: 0, duration: t))
        seat.runAction(.move(to: v(0, on ? -0.5 : 0, 0), duration: t))
        let armX: CGFloat = on ? -0.7 : 0
        leftArm.runAction(.rotateTo(x: armX, y: 0, z: -0.22, duration: t), forKey: "arm")
        rightArm.runAction(.rotateTo(x: armX, y: 0, z: 0.22, duration: t))
        shadow.isHidden = lying
    }

    func setLying(_ on: Bool) {
        lying = on
        shadow.isHidden = on
        if on { headPivot.removeAction(forKey: "headIdle") }
    }

    func setSleeping(_ on: Bool) {
        sleeping = on
        if on {
            headPivot.removeAction(forKey: "headIdle")
            headPivot.runAction(.rotateTo(x: 0.1, y: 0.15, z: 0.1, duration: 0.6))
        } else {
            headPivot.runAction(.sequence([.rotateTo(x: 0, y: 0, z: 0, duration: 0.4),
                                           .run { [weak self] _ in self?.startHeadIdle() }]))
        }
    }

    // MARK: Interactions (all absolute)

    private func resetJump() {
        jump.removeAllActions()
        jump.position = v(0, 0, 0)
        jump.scale = v(1, 1, 1)
        jump.eulerAngles = v(0, 0, 0)
    }

    func tap() {
        flash(eye: .happy, mouth: .happyOpen, duration: 0.9)
        resetJump()
        let up = SCNAction.move(to: v(0, 0.5, 0), duration: 0.17)
        up.timingMode = .easeOut
        let down = SCNAction.move(to: v(0, 0, 0), duration: 0.2)
        down.timingMode = .easeIn
        let s1 = SCNAction.scale(to: 1.07, duration: 0.17)
        let s2 = SCNAction.scale(to: 0.94, duration: 0.1)
        let s3 = SCNAction.scale(to: 1.0, duration: 0.12)
        jump.runAction(.sequence([.group([up, s1]), down, s2, s3]), forKey: "tap")
        if !sleeping && !lying { vPose(hold: 0.8) }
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
        resetJump()
        let up = SCNAction.move(to: v(0, 0.45, 0), duration: 0.2)
        up.timingMode = .easeOut
        let down = SCNAction.move(to: v(0, 0, 0), duration: 0.22)
        down.timingMode = .easeIn
        jump.runAction(.sequence([.repeat(.sequence([up, down]), count: 3), .move(to: v(0, 0, 0), duration: 0.01)]), forKey: "tap")
    }

    func flashSad() {
        flash(eye: .open, mouth: .sad, duration: 0.8)
    }

    func chew(times: Int, completion: (() -> Void)? = nil) {
        guard times > 0 else {
            flash(eye: .happy, mouth: .happyOpen, duration: 1.2)
            completion?()
            return
        }
        let open = times % 2 == 0
        flash(eye: .happy, mouth: open ? .eating : .flat, duration: 0.3)
        headPivot.runAction(.rotateTo(x: open ? 0.1 : 0.0, y: 0, z: 0, duration: 0.2))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.27) { [weak self] in
            self?.chew(times: times - 1, completion: completion)
        }
    }

    func wash() {
        flash(eye: .closed, mouth: .happyOpen, duration: 3.2)
        let emitter = SCNNode()
        emitter.position = v(0, 1.6, 0.3)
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
        seat.addChildNode(emitter)
        emitter.runAction(.sequence([.wait(duration: 5), .removeFromParentNode()]))

        let l = SCNAction.rotateTo(x: 0, y: 0, z: 0.09, duration: 0.12)
        let r = SCNAction.rotateTo(x: 0, y: 0, z: -0.09, duration: 0.12)
        let c = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.12)
        spin.removeAllActions()
        spin.runAction(.sequence([.repeat(.sequence([l, r]), count: 7), c]), forKey: "wash")
        leftArm.runAction(.sequence([
            .rotateTo(x: -1.2, y: 0, z: -0.5, duration: 0.2),
            .wait(duration: 2.6),
            .rotateTo(x: 0, y: 0, z: -0.22, duration: 0.25)
        ]), forKey: "arm")
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.3) { [weak self] in
            self?.vPose(hold: 0.8)
        }
    }

    // MARK: Gestures

    func setSpin(_ angle: Float) {
        spin.removeAllActions()
        spin.eulerAngles.y = max(-1.3, min(1.3, angle))
    }

    func resetSpin() {
        let back = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.5)
        back.timingMode = .easeInEaseOut
        spin.runAction(back, forKey: "unspin")
    }
}
