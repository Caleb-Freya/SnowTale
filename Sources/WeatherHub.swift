import Cocoa
import SpriteKit

// MARK: - 独立天气状态中心（飘雪 / 细雨）与雨丝构造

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
}
