import Cocoa
import SpriteKit

// MARK: - 独立天气状态中心（飘雪 / 细雨）与雨丝/雨伞构造

@MainActor
final class WeatherHub {
    @MainActor
    final class Raindrop {
        let node: SKSpriteNode
        var vy: CGFloat = -540
        var length: CGFloat = 22
        var thickness: CGFloat = 1.6
        var windFactor: CGFloat = 1.0
        var inFront = false
        var baseAlpha: CGFloat = 0.55
        init(texture: SKTexture) {
            node = SKSpriteNode(texture: texture)
            node.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        }
    }

    // 贴图缓存
    var rainTex: SKTexture?

    // 雨天节点
    let rainRoot = SKNode()
    var drops: [Raindrop] = []
    var dropPool: [Raindrop] = []
    var activeSplashes = 0
    var eaveDripAcc: CGFloat = 0
    var thunderFlashNode: SKSpriteNode?
    var thunderCooldown: CGFloat = 9.0

    // 小动物雨伞映射（ObjectIdentifier(buddy) -> umbrella SKNode）
    var umbrellas: [ObjectIdentifier: SKNode] = [:]

    // 融雪 & 自动轮换状态
    var meltAcc: CGFloat = 0
    var autoCycleAcc: CGFloat = 0
    var rainBubbleAcc: CGFloat = 8.0

    func ensureTextures() {
        if rainTex == nil { rainTex = Self.makeRaindropTexture() }
    }

    /// 修长晶莹雨丝贴图（头部亮、尾端柔和渐隐）
    private static func makeRaindropTexture() -> SKTexture {
        let w: CGFloat = 12, h: CGFloat = 64
        let img = NSImage(size: NSSize(width: w, height: h), flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cols = [
                CGColor(red: 0.88, green: 0.96, blue: 1.0, alpha: 0.95),
                CGColor(red: 0.76, green: 0.90, blue: 1.0, alpha: 0.62),
                CGColor(red: 0.68, green: 0.86, blue: 1.0, alpha: 0.0),
            ] as CFArray
            guard let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: cols, locations: [0, 0.35, 1]) else { return false }
            ctx.saveGState()
            let rect = CGRect(x: w * 0.30, y: 2, width: w * 0.40, height: h - 4)
            ctx.addPath(CGPath(roundedRect: rect, cornerWidth: w * 0.2, cornerHeight: w * 0.2, transform: nil))
            ctx.clip()
            ctx.drawLinearGradient(grad, start: CGPoint(x: w * 0.5, y: 2), end: CGPoint(x: w * 0.5, y: h - 2), options: [])
            ctx.restoreGState()
            return true
        }
        return SKTexture(image: img)
    }

    /// 给小动物撑起的迷你绘本风小雨伞（透明气泡伞 / 红白圣诞伞 / 奶油黄伞）
    static func makeMiniUmbrellaNode(style: Int) -> SKNode {
        let root = SKNode()
        root.zPosition = 3.5

        let canopyColor: NSColor
        let strokeColor: NSColor
        switch style % 3 {
        case 0: // 透明晴雨气泡伞
            canopyColor = NSColor(calibratedRed: 0.86, green: 0.95, blue: 1.0, alpha: 0.52)
            strokeColor = NSColor(calibratedRed: 0.96, green: 0.99, blue: 1.0, alpha: 0.88)
        case 1: // 暖红绘本小伞
            canopyColor = NSColor(calibratedRed: 0.90, green: 0.28, blue: 0.34, alpha: 0.92)
            strokeColor = NSColor(calibratedRed: 1.0, green: 0.90, blue: 0.86, alpha: 0.88)
        default: // 奶油柠黄小伞
            canopyColor = NSColor(calibratedRed: 0.99, green: 0.82, blue: 0.36, alpha: 0.90)
            strokeColor = NSColor(calibratedRed: 1.0, green: 0.96, blue: 0.82, alpha: 0.90)
        }

        // 伞柄 + J 形小弯钩
        let handlePath = CGMutablePath()
        handlePath.move(to: CGPoint(x: 0, y: 18))
        handlePath.addLine(to: CGPoint(x: 0, y: -12))
        handlePath.addQuadCurve(to: CGPoint(x: -5, y: -12), control: CGPoint(x: -2.5, y: -16.5))
        let handle = SKShapeNode(path: handlePath)
        handle.strokeColor = NSColor(calibratedRed: 0.52, green: 0.36, blue: 0.24, alpha: 0.95)
        handle.lineWidth = 1.8
        handle.lineCap = .round
        root.addChild(handle)

        // 伞面拱顶（三段波浪伞骨）
        let canopyPath = CGMutablePath()
        canopyPath.move(to: CGPoint(x: -20, y: 5))
        canopyPath.addQuadCurve(to: CGPoint(x: 0, y: 21), control: CGPoint(x: -16, y: 20))
        canopyPath.addQuadCurve(to: CGPoint(x: 20, y: 5), control: CGPoint(x: 16, y: 20))
        canopyPath.addQuadCurve(to: CGPoint(x: 7, y: 6.5), control: CGPoint(x: 13.5, y: 9.5))
        canopyPath.addQuadCurve(to: CGPoint(x: -7, y: 6.5), control: CGPoint(x: 0, y: 9.8))
        canopyPath.addQuadCurve(to: CGPoint(x: -20, y: 5), control: CGPoint(x: -13.5, y: 9.5))
        canopyPath.closeSubpath()

        let canopy = SKShapeNode(path: canopyPath)
        canopy.fillColor = canopyColor
        canopy.strokeColor = strokeColor
        canopy.lineWidth = 1.2
        root.addChild(canopy)

        // 细伞骨线条 + 顶部小珠子
        let ribPath = CGMutablePath()
        ribPath.move(to: CGPoint(x: 0, y: 21)); ribPath.addQuadCurve(to: CGPoint(x: -7, y: 6.5), control: CGPoint(x: -5.5, y: 15))
        ribPath.move(to: CGPoint(x: 0, y: 21)); ribPath.addQuadCurve(to: CGPoint(x: 7, y: 6.5), control: CGPoint(x: 5.5, y: 15))
        let ribs = SKShapeNode(path: ribPath)
        ribs.strokeColor = strokeColor.withAlphaComponent(0.68)
        ribs.lineWidth = 0.85
        root.addChild(ribs)

        let tip = SKShapeNode(circleOfRadius: 1.8)
        tip.fillColor = strokeColor
        tip.strokeColor = .clear
        tip.position = CGPoint(x: 0, y: 22.5)
        root.addChild(tip)

        return root
    }
}
