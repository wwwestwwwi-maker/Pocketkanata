import UIKit

enum Draw {
    private static let ink = UIColor(red: 0.27, green: 0.16, blue: 0.30, alpha: 1)
    private static let rgb = CGColorSpaceCreateDeviceRGB()

    // MARK: Eyes (256x256)

    static func eye(_ style: EyeStyle, flip: Bool) -> UIImage {
        let size = CGSize(width: 256, height: 256)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let c = ctx.cgContext
            if flip {
                c.translateBy(x: size.width, y: 0)
                c.scaleBy(x: -1, y: 1)
            }
            c.setLineCap(.round)

            switch style {
            case .open:
                let eyeRect = CGRect(x: 34, y: 40, width: 188, height: 196)
                c.saveGState()
                UIBezierPath(ovalIn: eyeRect).addClip()
                let cols: [CGColor] = [
                    UIColor(red: 0.80, green: 0.36, blue: 0.14, alpha: 1).cgColor,
                    UIColor(red: 1.00, green: 0.84, blue: 0.38, alpha: 1).cgColor
                ]
                if let grad = CGGradient(colorsSpace: rgb, colors: cols as CFArray, locations: [0, 1]) {
                    c.drawLinearGradient(grad, start: CGPoint(x: 0, y: 40), end: CGPoint(x: 0, y: 236), options: [])
                }
                UIColor(red: 0.30, green: 0.12, blue: 0.14, alpha: 1).setFill()
                UIBezierPath(ovalIn: CGRect(x: 92, y: 84, width: 76, height: 112)).fill()
                UIColor.white.setFill()
                UIBezierPath(ovalIn: CGRect(x: 66, y: 62, width: 60, height: 60)).fill()
                UIBezierPath(ovalIn: CGRect(x: 150, y: 150, width: 28, height: 28)).fill()
                UIBezierPath(ovalIn: CGRect(x: 128, y: 178, width: 14, height: 14)).fill()
                c.restoreGState()

                ink.setStroke()
                let ring = UIBezierPath(ovalIn: eyeRect)
                ring.lineWidth = 9
                ring.stroke()
                let lid = UIBezierPath()
                lid.lineWidth = 20
                lid.lineCapStyle = .round
                lid.move(to: CGPoint(x: 24, y: 112))
                lid.addQuadCurve(to: CGPoint(x: 232, y: 100), controlPoint: CGPoint(x: 120, y: 12))
                lid.stroke()
                let lash = UIBezierPath()
                lash.lineWidth = 11
                lash.lineCapStyle = .round
                lash.move(to: CGPoint(x: 30, y: 98))
                lash.addLine(to: CGPoint(x: 10, y: 72))
                lash.stroke()

            case .closed:
                ink.setStroke()
                let p = UIBezierPath()
                p.lineWidth = 15
                p.lineCapStyle = .round
                p.move(to: CGPoint(x: 34, y: 128))
                p.addQuadCurve(to: CGPoint(x: 222, y: 128), controlPoint: CGPoint(x: 128, y: 186))
                p.stroke()
                let lash = UIBezierPath()
                lash.lineWidth = 11
                lash.lineCapStyle = .round
                lash.move(to: CGPoint(x: 38, y: 132))
                lash.addLine(to: CGPoint(x: 18, y: 110))
                lash.stroke()

            case .happy:
                ink.setStroke()
                let p = UIBezierPath()
                p.lineWidth = 16
                p.lineCapStyle = .round
                p.move(to: CGPoint(x: 34, y: 170))
                p.addQuadCurve(to: CGPoint(x: 222, y: 170), controlPoint: CGPoint(x: 128, y: 64))
                p.stroke()
            }
        }
    }

    // MARK: Mouths (256x128)

    static func mouth(_ style: MouthStyle) -> UIImage {
        let size = CGSize(width: 256, height: 128)
        let pink = UIColor(red: 0.93, green: 0.45, blue: 0.52, alpha: 1)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let c = ctx.cgContext
            c.setLineCap(.round)
            ink.setStroke()
            switch style {
            case .cat:
                let p = UIBezierPath()
                p.lineWidth = 9
                p.lineCapStyle = .round
                p.move(to: CGPoint(x: 62, y: 46))
                p.addQuadCurve(to: CGPoint(x: 128, y: 50), controlPoint: CGPoint(x: 94, y: 104))
                p.addQuadCurve(to: CGPoint(x: 194, y: 46), controlPoint: CGPoint(x: 162, y: 104))
                p.stroke()
            case .happyOpen:
                let p = UIBezierPath()
                p.move(to: CGPoint(x: 62, y: 22))
                p.addLine(to: CGPoint(x: 194, y: 22))
                p.addQuadCurve(to: CGPoint(x: 62, y: 22), controlPoint: CGPoint(x: 128, y: 150))
                p.close()
                pink.setFill()
                p.fill()
                c.saveGState()
                p.addClip()
                UIColor(red: 1.0, green: 0.72, blue: 0.75, alpha: 1).setFill()
                UIBezierPath(ovalIn: CGRect(x: 92, y: 74, width: 72, height: 44)).fill()
                c.restoreGState()
                p.lineWidth = 7
                p.lineJoinStyle = .round
                p.stroke()
            case .eating:
                let o = UIBezierPath(ovalIn: CGRect(x: 88, y: 20, width: 80, height: 76))
                pink.setFill()
                o.fill()
                o.lineWidth = 7
                o.stroke()
            case .flat:
                let p = UIBezierPath()
                p.lineWidth = 8
                p.lineCapStyle = .round
                p.move(to: CGPoint(x: 86, y: 56))
                p.addLine(to: CGPoint(x: 170, y: 56))
                p.stroke()
            case .sad:
                let p = UIBezierPath()
                p.lineWidth = 9
                p.lineCapStyle = .round
                p.move(to: CGPoint(x: 76, y: 82))
                p.addQuadCurve(to: CGPoint(x: 180, y: 82), controlPoint: CGPoint(x: 128, y: 30))
                p.stroke()
            case .sleepy:
                let o = UIBezierPath(ovalIn: CGRect(x: 108, y: 34, width: 40, height: 34))
                pink.withAlphaComponent(0.9).setFill()
                o.fill()
                o.lineWidth = 6
                o.stroke()
            }
        }
    }

    // MARK: Small bits

    static func blush() -> UIImage {
        let size = CGSize(width: 128, height: 128)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cols: [CGColor] = [
                UIColor(red: 1.0, green: 0.45, blue: 0.55, alpha: 0.6).cgColor,
                UIColor(red: 1.0, green: 0.45, blue: 0.55, alpha: 0.0).cgColor
            ]
            if let g = CGGradient(colorsSpace: rgb, colors: cols as CFArray, locations: [0, 1]) {
                ctx.cgContext.drawRadialGradient(g, startCenter: CGPoint(x: 64, y: 64), startRadius: 0,
                                                 endCenter: CGPoint(x: 64, y: 64), endRadius: 62, options: [])
            }
        }
    }

    static func shadow() -> UIImage {
        let size = CGSize(width: 256, height: 256)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cols: [CGColor] = [
                UIColor(white: 0, alpha: 0.35).cgColor,
                UIColor(white: 0, alpha: 0.0).cgColor
            ]
            if let g = CGGradient(colorsSpace: rgb, colors: cols as CFArray, locations: [0, 1]) {
                ctx.cgContext.drawRadialGradient(g, startCenter: CGPoint(x: 128, y: 128), startRadius: 0,
                                                 endCenter: CGPoint(x: 128, y: 128), endRadius: 126, options: [])
            }
        }
    }

    static func bubble() -> UIImage {
        let size = CGSize(width: 64, height: 64)
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIColor(red: 0.8, green: 0.93, blue: 1.0, alpha: 0.45).setFill()
            UIBezierPath(ovalIn: CGRect(x: 3, y: 3, width: 58, height: 58)).fill()
            UIColor(white: 1, alpha: 0.95).setStroke()
            let ring = UIBezierPath(ovalIn: CGRect(x: 3, y: 3, width: 58, height: 58))
            ring.lineWidth = 3
            ring.stroke()
            UIColor.white.setFill()
            UIBezierPath(ovalIn: CGRect(x: 14, y: 12, width: 14, height: 10)).fill()
        }
    }

    static func letter(_ s: String, color: UIColor) -> UIImage {
        let size = CGSize(width: 128, height: 128)
        return UIGraphicsImageRenderer(size: size).image { _ in
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 110, weight: .heavy),
                .foregroundColor: color
            ]
            let str = NSString(string: s)
            let sz = str.size(withAttributes: attrs)
            str.draw(at: CGPoint(x: (size.width - sz.width) / 2, y: (size.height - sz.height) / 2), withAttributes: attrs)
        }
    }

    /// Star outline path (y up, for SCNShape).
    static func starPath(radius: CGFloat) -> UIBezierPath {
        let p = UIBezierPath()
        let inner = radius * 0.48
        for i in 0..<10 {
            let r = i % 2 == 0 ? radius : inner
            let a = CGFloat(i) * .pi / 5 - .pi / 2
            let pt = CGPoint(x: cos(a) * r, y: -sin(a) * r)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.close()
        return p
    }
}
