import SwiftUI
import SceneKit

struct KonataSceneView: UIViewRepresentable {
    let konata: KonataScene
    let onTap: () -> Void

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = konata.scene
        view.pointOfView = konata.cameraNode
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.preferredFramesPerSecond = 60
        view.isPlaying = true

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.tapped(_:)))
        let pan = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.panned(_:)))
        view.addGestureRecognizer(tap)
        view.addGestureRecognizer(pan)
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.onTap = onTap
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(konata: konata, onTap: onTap)
    }

    final class Coordinator: NSObject {
        let konata: KonataScene
        var onTap: () -> Void

        init(konata: KonataScene, onTap: @escaping () -> Void) {
            self.konata = konata
            self.onTap = onTap
        }

        @objc func tapped(_ g: UITapGestureRecognizer) {
            guard let view = g.view as? SCNView else { return }
            let p = g.location(in: view)
            let hits = view.hitTest(p, options: nil)
            if hits.contains(where: { konata.isPartOfCharacter($0.node) }) {
                onTap()
            }
        }

        @objc func panned(_ g: UIPanGestureRecognizer) {
            let t = g.translation(in: g.view)
            switch g.state {
            case .changed:
                konata.spin(by: Float(t.x) * 0.012)
            case .ended, .cancelled, .failed:
                konata.resetSpin()
            default:
                break
            }
        }
    }
}
