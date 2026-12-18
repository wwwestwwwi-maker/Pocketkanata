import SceneKit
import SwiftUI
import UIKit

enum MiniGame: String, Identifiable, CaseIterable {
    case catchFood, stars, whack, rhythm, memory
    var id: String { rawValue }

    var title: String {
        switch self {
        case .catchFood: return "Лови еду"
        case .stars: return "Звёздопад"
        case .whack: return "Мочи-кроты"
        case .rhythm: return "Ритм-тап"
        case .memory: return "Память"
        }
    }
    var symbol: String {
        switch self {
        case .catchFood: return "basket.fill"
        case .stars: return "star.fill"
        case .whack: return "hammer.fill"
        case .rhythm: return "music.note"
        case .memory: return "square.grid.2x2.fill"
        }
    }
    var info: String {
        switch self {
        case .catchFood: return "Води Юми пальцем и лови вкусняшки в корзинку. Брокколи не лови!"
        case .stars: return "Тапай по звёздам, пока они не исчезли. Бомбы обходи!"
        case .whack: return "Лупи мочи-зверюшек, которые вылезают из норок. Бомбы не трогай!"
        case .rhythm: return "Тапай по дорожке, когда еда пролетает через линию."
        case .memory: return "Найди все пары 3D-карточек за минимум ходов."
        }
    }

    func make() -> Game3D {
        switch self {
        case .catchFood: return CatchGame3D()
        case .stars: return StarsGame3D()
        case .whack: return WhackGame3D()
        case .rhythm: return RhythmGame3D()
        case .memory: return Game3D()
        }
    }
}

// MARK: - Base

class Game3D: NSObject, SCNSceneRendererDelegate, ObservableObject {
    let scene = SCNScene()
    let cameraNode = SCNNode()
    let hero = Character3D()
    let halfW: Float = 2.2
    var halfH: Float = 4.8

    @Published var score = 0
    @Published var timeLeft = 30
    @Published var started = false
    @Published var finished = false

    var duration: Double { 30 }
    var reward: Int { max(1, rawScore / 2) }
    var rawScore = 0
    var elapsed: Double = 0
    var running = false
    private var lastTime: TimeInterval = 0
    private var didSetup = false

    override init() {
        super.init()
        scene.background.contents = UIColor.clear
        let amb = SCNNode()
        amb.light = SCNLight()
        amb.light?.type = .ambient
        amb.light?.intensity = 750
        scene.rootNode.addChildNode(amb)
        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = 850
        key.eulerAngles = v(-0.5, 0.3, 0)
        scene.rootNode.addChildNode(key)

        let cam = SCNCamera()
        cam.projectionDirection = .horizontal
        cam.fieldOfView = CGFloat(2 * atan(Double(halfW) / 12) * 180 / Double.pi)
        cameraNode.camera = cam
        cameraNode.position = v(0, 0, 12)
        scene.rootNode.addChildNode(cameraNode)
    }

    func setSize(_ s: CGSize) {
        guard s.width > 0, s.height > 0 else { return }
        halfH = halfW * Float(s.height / s.width)
        if !didSetup {
            didSetup = true
            setup()
        }
    }

    func placeHero(scale: Double, x: Float = 0) {
        hero.root.scale = v(scale, scale, scale)
        hero.root.position = SCNVector3(x, -halfH + 0.25, 0)
        scene.rootNode.addChildNode(hero.root)
    }

    func begin() {
        started = true
        running = true
    }

    func add(_ n: Int) {
        rawScore = max(0, rawScore + n)
        let s = rawScore
        DispatchQueue.main.async { self.score = s }
    }

    func worldPoint(_ p: CGPoint, in size: CGSize) -> (Float, Float) {
        let x = (Float(p.x / size.width) - 0.5) * 2 * halfW
        let y = -(Float(p.y / size.height) - 0.5) * 2 * halfH
        return (x, y)
    }

    /// Walks up to a node whose name has the given prefix.
    func tagged(_ hits: [SCNHitTestResult], prefix: String) -> SCNNode? {
        for h in hits {
            var cur: SCNNode? = h.node
            while let c = cur {
                if let name = c.name, name.hasPrefix(prefix) { return c }
                cur = c.parent
            }
        }
        return nil
    }

    // overridable
    func setup() {}
    func update(dt: Double) {}
    func tap(x: Float, y: Float, hits: [SCNHitTestResult]) {}
    func drag(x: Float) {}

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if lastTime == 0 { lastTime = time }
        let dt = min(0.05, time - lastTime)
        lastTime = time
        guard running else { return }
        elapsed += dt
        update(dt: dt)
        let left = max(0, Int(ceil(duration - elapsed)))
        if left != timeLeft {
            DispatchQueue.main.async { self.timeLeft = left }
        }
        if elapsed >= duration {
            running = false
            DispatchQueue.main.async {
                self.finished = true
                self.hero.celebrate()
            }
        }
    }
}

// MARK: - Catch food

final class CatchGame3D: Game3D {
    private struct Falling { let node: SCNNode; let good: Bool; let speed: Float }
    private var items: [Falling] = []
    private let basket = Props3D.make(.basket)
    private var heroX: Float = 0
    private var spawnT = 0.5

    override func setup() {
        placeHero(scale: 0.42)
        basket.scale = v(1.1, 1.1, 1.1)
        basket.position = SCNVector3(0, -halfH + 1.3, 0.6)
        scene.rootNode.addChildNode(basket)
    }

    override func drag(x: Float) {
        heroX = max(-halfW + 0.6, min(halfW - 0.6, x))
        hero.root.position.x = heroX
        basket.position.x = heroX
    }

    private func spawn() {
        let good = Double.random(in: 0...1) > 0.25
        let kind: PropKind = good ? (PropKind.goodFoods.randomElement() ?? .onigiri) : .broccoli
        let n = Props3D.make(kind)
        n.scale = v(0.55, 0.55, 0.55)
        n.position = SCNVector3(Float.random(in: (-halfW + 0.5)...(halfW - 0.5)), halfH + 0.7, 0)
        scene.rootNode.addChildNode(n)
        let boost = 1 + Float(elapsed / duration) * 0.6
        items.append(Falling(node: n, good: good, speed: Float.random(in: 2.0...3.4) * boost))
    }

    override func update(dt: Double) {
        spawnT -= dt
        if spawnT <= 0 {
            spawnT = Double.random(in: 0.35...0.7) * max(0.55, 1 - elapsed / duration * 0.4)
            spawn()
        }
        var keep: [Falling] = []
        let by = basket.position.y + 0.15
        for f in items {
            f.node.position.y -= f.speed * Float(dt)
            f.node.eulerAngles.y += Float(dt) * 2.5
            if abs(f.node.position.x - heroX) < 0.75 && abs(f.node.position.y - by) < 0.4 {
                if f.good {
                    add(1)
                    hero.flash(eye: .happy, mouth: .happyOpen, duration: 0.4)
                } else {
                    add(-2)
                    hero.flashSad()
                }
                f.node.removeFromParentNode()
                continue
            }
            if f.node.position.y < -halfH - 1 { f.node.removeFromParentNode(); continue }
            keep.append(f)
        }
        items = keep
    }
}

// MARK: - Stars

final class StarsGame3D: Game3D {
    private struct Target { let node: SCNNode; let born: Double }
    private var targets: [Target] = []
    private var spawnT = 0.4
    override var duration: Double { 25 }
    override var reward: Int { max(1, rawScore) }

    override func setup() {
        placeHero(scale: 0.36)
    }

    override func update(dt: Double) {
        spawnT -= dt
        if spawnT <= 0 {
            spawnT = max(0.35, 0.7 - elapsed / duration * 0.3)
            let bomb = Double.random(in: 0...1) < 0.2
            let n = Props3D.make(bomb ? .bomb : .star)
            n.name = bomb ? "bomb" : "star"
            n.position = SCNVector3(Float.random(in: (-halfW + 0.6)...(halfW - 0.6)),
                                    Float.random(in: (-halfH + 3.0)...(halfH - 1.6)), 0)
            n.scale = v(0.01, 0.01, 0.01)
            scene.rootNode.addChildNode(n)
            n.runAction(.scale(to: 1.1, duration: 0.18))
            n.runAction(.repeatForever(.rotateBy(x: 0, y: 3, z: 0, duration: 1.6)))
            targets.append(Target(node: n, born: elapsed))
        }
        targets = targets.filter { t in
            if elapsed - t.born > 1.4 {
                t.node.runAction(.sequence([.scale(to: 0.01, duration: 0.15), .removeFromParentNode()]))
                return false
            }
            return true
        }
    }

    override func tap(x: Float, y: Float, hits: [SCNHitTestResult]) {
        guard running else { return }
        var cur: SCNNode?
        for h in hits {
            var c: SCNNode? = h.node
            while let n = c {
                if n.name == "star" || n.name == "bomb" { cur = n; break }
                c = n.parent
            }
            if cur != nil { break }
        }
        guard let node = cur, let idx = targets.firstIndex(where: { $0.node === node }) else { return }
        targets.remove(at: idx)
        if node.name == "bomb" {
            add(-3)
            hero.flashSad()
        } else {
            add(1)
            hero.flash(eye: .happy, mouth: .happyOpen, duration: 0.4)
        }
        node.removeAllActions()
        node.runAction(.sequence([.group([.scale(to: 1.8, duration: 0.15), .fadeOut(duration: 0.15)]), .removeFromParentNode()]))
    }
}

// MARK: - Whack

final class WhackGame3D: Game3D {
    private final class Slot {
        var blob: SCNNode?
        var until: Double = 0
    }
    private var slots: [Slot] = []
    private var holes: [SCNVector3] = []
    private var spawnT = 0.5
    override var duration: Double { 30 }
    override var reward: Int { max(1, rawScore) }

    override func setup() {
        placeHero(scale: 0.34)
        let xs: [Float] = [-1.4, 0, 1.4]
        let ys: [Float] = [1.8, 0.2, -1.4]
        for y in ys {
            for x in xs {
                let h = Props3D.make(.hole)
                h.position = SCNVector3(x, y, 0)
                h.eulerAngles = v(0.5, 0, 0)
                scene.rootNode.addChildNode(h)
                holes.append(SCNVector3(x, y, 0))
                slots.append(Slot())
            }
        }
    }

    override func update(dt: Double) {
        for s in slots {
            if let b = s.blob, elapsed > s.until {
                b.runAction(.sequence([.moveBy(x: 0, y: -0.9, z: 0, duration: 0.15), .removeFromParentNode()]))
                s.blob = nil
            }
        }
        spawnT -= dt
        if spawnT <= 0 {
            spawnT = max(0.35, 0.8 - elapsed / duration * 0.4)
            let free = slots.indices.filter { slots[$0].blob == nil }
            guard let i = free.randomElement() else { return }
            let bomb = Double.random(in: 0...1) < 0.2
            let n = Props3D.make(bomb ? .bomb : .blob)
            n.name = (bomb ? "bomb:" : "blob:") + String(i)
            let p = holes[i]
            n.position = SCNVector3(p.x, p.y - 0.7, 0.2)
            n.scale = v(0.9, 0.9, 0.9)
            scene.rootNode.addChildNode(n)
            n.runAction(.move(to: SCNVector3(p.x, p.y + 0.25, 0.2), duration: 0.15))
            slots[i].blob = n
            slots[i].until = elapsed + max(0.7, 1.2 - elapsed / duration * 0.4)
        }
    }

    override func tap(x: Float, y: Float, hits: [SCNHitTestResult]) {
        guard running else { return }
        for h in hits {
            var c: SCNNode? = h.node
            while let n = c {
                if let name = n.name, name.hasPrefix("blob:") || name.hasPrefix("bomb:") {
                    let parts = name.split(separator: ":")
                    guard parts.count == 2, let i = Int(parts[1]), i < slots.count, slots[i].blob === n else { return }
                    slots[i].blob = nil
                    if name.hasPrefix("bomb") { add(-3); hero.flashSad() } else { add(1); hero.flash(eye: .happy, mouth: .happyOpen, duration: 0.4) }
                    n.runAction(.sequence([.group([.scale(to: 0.1, duration: 0.15), .fadeOut(duration: 0.15)]), .removeFromParentNode()]))
                    return
                }
                c = n.parent
            }
        }
    }
}

// MARK: - Rhythm

final class RhythmGame3D: Game3D {
    private struct Note { let node: SCNNode; let lane: Int }
    private var notes: [Note] = []
    private let lanes: [Float] = [-1.4, 0, 1.4]
    private var lineY: Float = -1.5
    private var spawnT = 0.5
    private let speed: Float = 3.4
    override var reward: Int { max(1, rawScore / 2) }

    override func setup() {
        placeHero(scale: 0.34)
        lineY = -halfH + 2.8
        for x in lanes {
            let pad = SCNCylinder(radius: 0.6, height: 0.08)
            pad.firstMaterial = Props3D.mat(1, 0.6, 0.8, spec: 0.3, alpha: 0.6)
            let pn = SCNNode(geometry: pad)
            pn.position = SCNVector3(x, lineY, -0.3)
            pn.eulerAngles = v(Double.pi / 2, 0, 0)
            scene.rootNode.addChildNode(pn)
            let rail = SCNBox(width: 0.06, height: CGFloat(halfH * 2), length: 0.02, chamferRadius: 0)
            rail.firstMaterial = Props3D.mat(1, 1, 1, spec: 0, alpha: 0.35)
            let rn = SCNNode(geometry: rail)
            rn.position = SCNVector3(x, 0, -0.4)
            scene.rootNode.addChildNode(rn)
        }
    }

    override func update(dt: Double) {
        spawnT -= dt
        if spawnT <= 0 {
            spawnT = 0.55
            let lane = Int.random(in: 0..<3)
            let n = Props3D.make(PropKind.goodFoods.randomElement() ?? .onigiri)
            n.scale = v(0.55, 0.55, 0.55)
            n.position = SCNVector3(lanes[lane], halfH + 0.6, 0)
            scene.rootNode.addChildNode(n)
            notes.append(Note(node: n, lane: lane))
        }
        var keep: [Note] = []
        for note in notes {
            note.node.position.y -= speed * Float(dt)
            note.node.eulerAngles.y += Float(dt) * 2
            if note.node.position.y < lineY - 1.0 {
                note.node.removeFromParentNode()
            } else {
                keep.append(note)
            }
        }
        notes = keep
    }

    override func tap(x: Float, y: Float, hits: [SCNHitTestResult]) {
        guard running else { return }
        var lane = 0
        var best: Float = .greatestFiniteMagnitude
        for (i, lx) in lanes.enumerated() where abs(lx - x) < best {
            best = abs(lx - x)
            lane = i
        }
        let candidates = notes.enumerated().filter { $0.element.lane == lane && abs($0.element.node.position.y - lineY) < 0.9 }
        guard let pick = candidates.min(by: { abs($0.element.node.position.y - lineY) < abs($1.element.node.position.y - lineY) }) else { return }
        let d = abs(pick.element.node.position.y - lineY)
        add(d < 0.35 ? 2 : 1)
        hero.flash(eye: .happy, mouth: .happyOpen, duration: 0.35)
        pick.element.node.runAction(.sequence([.group([.scale(to: 1.4, duration: 0.12), .fadeOut(duration: 0.12)]), .removeFromParentNode()]))
        notes.remove(at: pick.offset)
    }
}

// MARK: - SwiftUI

struct Game3DView: UIViewRepresentable {
    let game: Game3D

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = game.scene
        view.pointOfView = game.cameraNode
        view.backgroundColor = .clear
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.delegate = game
        view.isPlaying = true
        view.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:))))
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.panned(_:)))
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(game: game) }

    final class Coordinator: NSObject {
        let game: Game3D
        init(game: Game3D) { self.game = game }

        @objc func tapped(_ g: UITapGestureRecognizer) {
            guard let view = g.view as? SCNView else { return }
            let p = g.location(in: view)
            let (x, y) = game.worldPoint(p, in: view.bounds.size)
            let hits = view.hitTest(p, options: nil)
            game.tap(x: x, y: y, hits: hits)
            game.drag(x: x)
        }

        @objc func panned(_ g: UIPanGestureRecognizer) {
            guard let view = g.view as? SCNView else { return }
            let (x, _) = game.worldPoint(g.location(in: view), in: view.bounds.size)
            game.drag(x: x)
        }
    }
}

struct GameHost: View {
    let kind: MiniGame
    let onFinish: (Int) -> Void
    let onClose: () -> Void

    var body: some View {
        if kind == .memory {
            MemoryGameView(onFinish: onFinish, onClose: onClose)
        } else {
            Arcade3DScreen(kind: kind, onFinish: onFinish, onClose: onClose)
        }
    }
}

struct Arcade3DScreen: View {
    let kind: MiniGame
    let onFinish: (Int) -> Void
    let onClose: () -> Void
    @StateObject private var game: Game3D

    init(kind: MiniGame, onFinish: @escaping (Int) -> Void, onClose: @escaping () -> Void) {
        self.kind = kind
        self.onFinish = onFinish
        self.onClose = onClose
        _game = StateObject(wrappedValue: kind.make())
    }

    var body: some View {
        ZStack {
            Theme.gameBackground.ignoresSafeArea()
            GeometryReader { geo in
                Game3DView(game: game)
                    .onAppear { game.setSize(geo.size) }
            }
            .ignoresSafeArea()

            VStack {
                HStack(spacing: 10) {
                    HUDChip(symbol: "star.fill", text: "\(game.score)")
                    HUDChip(symbol: "timer", text: "\(game.timeLeft)")
                    Spacer()
                    CloseButton(action: onClose)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                Spacer()
            }

            if !game.started {
                InfoCard(title: kind.title, text: kind.info, button: "Начать") { game.begin() }
            }
            if game.finished {
                ResultCard(title: "Готово!", subtitle: "Очки: \(game.score)", coins: game.reward) { onFinish(game.reward) }
            }
        }
    }
}

// MARK: - Memory (3D icons)

struct MemoryCard: Identifiable {
    let id: Int
    let kind: PropKind
    var up = false
    var matched = false
}

struct MemoryGameView: View {
    let onFinish: (Int) -> Void
    let onClose: () -> Void

    @State private var cards: [MemoryCard] = MemoryGameView.makeCards()
    @State private var moves = 0
    @State private var locked = false
    @State private var finished = false
    @State private var started = false

    private var reward: Int { max(4, 24 - moves) }

    static func makeCards() -> [MemoryCard] {
        let kinds: [PropKind] = [.onigiri, .cornet, .ramune, .donut, .pizza, .cake, .star, .blob]
        var result: [MemoryCard] = []
        for (i, k) in (kinds + kinds).shuffled().enumerated() {
            result.append(MemoryCard(id: i, kind: k))
        }
        return result
    }

    var body: some View {
        ZStack {
            Theme.gameBackground.ignoresSafeArea()
            VStack(spacing: 16) {
                HStack {
                    HUDChip(symbol: "arrow.triangle.2.circlepath", text: "Ходов: \(moves)")
                    Spacer()
                    CloseButton(action: onClose)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                    ForEach(cards.indices, id: \.self) { i in
                        cardView(cards[i]).onTapGesture { flip(i) }
                    }
                }
                .padding(.horizontal, 16)
                Spacer()
            }
            if !started {
                InfoCard(title: "Память", text: MiniGame.memory.info, button: "Начать") { started = true }
            }
            if finished {
                ResultCard(title: "Все пары!", subtitle: "Ходов: \(moves)", coins: reward) { onFinish(reward) }
            }
        }
    }

    private func cardView(_ c: MemoryCard) -> some View {
        ZStack {
            if c.up || c.matched {
                PropIcon(kind: c.kind, size: 78)
            } else {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.pink, Theme.lav], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 78, height: 78)
                Image(systemName: "sparkles")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
            }
        }
        .frame(height: 80)
        .opacity(c.matched ? 0.55 : 1)
    }

    private func flip(_ i: Int) {
        guard started, !locked, !finished, !cards[i].up, !cards[i].matched else { return }
        cards[i].up = true
        let ups = cards.indices.filter { cards[$0].up && !cards[$0].matched }
        if ups.count == 2 {
            moves += 1
            locked = true
            let a = ups[0]
            let b = ups[1]
            if cards[a].kind == cards[b].kind {
                cards[a].matched = true
                cards[b].matched = true
                locked = false
                if cards.allSatisfy({ $0.matched }) { finished = true }
            } else {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    cards[a].up = false
                    cards[b].up = false
                    locked = false
                }
            }
        }
    }
}
