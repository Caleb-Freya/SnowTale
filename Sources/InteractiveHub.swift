import Cocoa
import SpriteKit

// MARK: - 互动乐园状态中心（精简清爽版）

@MainActor
final class InteractiveHub {
    final class HideSeekItem {
        let node: SKNode
        let targetWinID: Int
        let side: CGFloat
        var pos: CGPoint
        var age: CGFloat = 0
        init(node: SKNode, targetWinID: Int, side: CGFloat, pos: CGPoint) {
            self.node = node; self.targetWinID = targetWinID; self.side = side; self.pos = pos
        }
    }
    final class PhotoOrnament {
        let node: SKNode
        let path: String
        weak var tree: SnowScene.ChristmasTree?
        init(node: SKNode, path: String, tree: SnowScene.ChristmasTree) {
            self.node = node; self.path = path; self.tree = tree
        }
    }

    var hideSeek: HideSeekItem?
    var lastChatBubbleT: CGFloat = -10
    var lastBallChaseT: CGFloat = -10

    // 精致缆车状态（高窗口边缘 -> 低窗口边缘，单向滑行并在低位渐隐）
    var cableRoot: SKNode?
    var cableRope: SKShapeNode?
    var cableRopeShadow: SKShapeNode?
    var cableBulbsRoot: SKNode?
    var cableBulbs: [SnowScene.GarlandBulb] = []
    var cableCar: SKNode?
    var cableProg: CGFloat = 0.0
    var cableCooldown: CGFloat = 0.0
    var lastCableKey: String = ""
    var lastCablePreset: Int = -1
    var lastKeyIdleSeconds: Double = 999
    var lastTypeBounceT: CGFloat = -10
    var lastHopOverT: CGFloat = -10

    var manualPlowIndex: Int?
    var giftCatchCombo = 0
    var lastGiftCatchT: CGFloat = -20

    var photoOrnaments: [PhotoOrnament] = []
    var photoViewerNode: SKNode?
    var timeCheckAcc: CGFloat = 14.0
    var lastSleepBubbleT: CGFloat = -30
    var diamondDust: [(node: SKSpriteNode, vx: CGFloat, vy: CGFloat, phase: CGFloat, freq: CGFloat, baseSize: CGFloat)] = []
    var flakeGlintAcc: CGFloat = 0
    final class HotAirBalloon {
        let root: SKNode
        var x: CGFloat
        var y: CGFloat
        var phase: CGFloat
        var landed = false
        init(root: SKNode, x: CGFloat, y: CGFloat, phase: CGFloat) {
            self.root = root; self.x = x; self.y = y; self.phase = phase
        }
    }
    var balloons: [HotAirBalloon] = []
    var balloonAutoAcc: CGFloat = 0
    var isDraggingExtra = false
}

// MARK: - 宠物防穿模、气泡吐槽、打雪仗与捉迷藏

extension SnowScene {
    func stepInteractiveSystems(_ dt: CGFloat) {
        if hasFullscreenApp { return }
        stepDiamondSnowGlints(dt)
        stepHotAirBalloons(dt)
        stepTypingSnowBounce(dt)
        stepInteractivePets(dt)
        stepWindowCableCar(dt)
        stepManualPlow(dt)
        stepTimeOfDayAndSleep(dt)
    }

    func hasInteractiveHit(at m: CGPoint) -> Bool {
        if interactive.photoViewerNode != nil { return true }
        if let hs = interactive.hideSeek, hypot(m.x - hs.pos.x, m.y - hs.pos.y) < 30 { return true }
        if Cfg.manualPlowEnabled && cleanupActive && sweepers.contains(where: { hypot(m.x - $0.node.position.x, m.y - ($0.node.position.y + 14)) < 46 }) { return true }
        if Cfg.photoWishTreeEnabled && interactive.photoOrnaments.contains(where: {
            guard let p = $0.node.parent else { return false }
            let wp = p.convert($0.node.position, to: self)
            return hypot(m.x - wp.x, m.y - wp.y) < 18
        }) { return true }
        return false
    }

    func handleInteractiveMouseDown(at m: CGPoint) -> Bool {
        if tryOpenPhotoOrnament(at: m) { return true }
        if tryToggleManualPlow(at: m) { return true }
        if let hs = interactive.hideSeek, hypot(m.x - hs.pos.x, m.y - hs.pos.y) < 32 {
            let foundPos = hs.pos
            hs.node.removeAllActions()
            hs.node.removeFromParent()
            interactive.hideSeek = nil
            spawnBurstParticles(at: foundPos, hearts: true)
            showSpeechBubble("被你找到啦！🎉", at: CGPoint(x: foundPos.x, y: foundPos.y + 24), duration: 2.6)
            return true
        }
        return false
    }

    func showSpeechBubble(_ text: String, at pos: CGPoint, duration: TimeInterval = 2.6) {
        let holder = SKNode()
        holder.position = CGPoint(x: max(75, min(size.width - 75, pos.x)), y: min(size.height - 42, pos.y))
        holder.zPosition = 28

        let lbl = SKLabelNode(text: text)
        lbl.fontName = "PingFangSC-Medium"
        lbl.fontSize = 11.5
        lbl.fontColor = NSColor(calibratedRed: 0.18, green: 0.14, blue: 0.16, alpha: 1)
        lbl.verticalAlignmentMode = .center
        lbl.horizontalAlignmentMode = .center

        let padW = max(56, lbl.frame.width + 18)
        let bg = SKShapeNode(rectOf: CGSize(width: padW, height: 24), cornerRadius: 11)
        bg.fillColor = NSColor(calibratedRed: 1.0, green: 0.98, blue: 0.94, alpha: 0.94)
        bg.strokeColor = NSColor(calibratedRed: 0.95, green: 0.78, blue: 0.52, alpha: 0.85)
        bg.lineWidth = 1.2
        holder.addChild(bg)
        holder.addChild(lbl)

        holder.setScale(0.2)
        holder.alpha = 0
        world.addChild(holder)
        holder.run(.sequence([
            .group([.scale(to: 1.0, duration: 0.18), .fadeIn(withDuration: 0.15)]),
            .wait(forDuration: duration),
            .group([.moveBy(x: 0, y: 14, duration: 0.3), .fadeOut(withDuration: 0.3)]),
            .removeFromParent()
        ]))
    }

    func startHideAndSeek() {
        interactive.hideSeek?.node.removeFromParent()
        interactive.hideSeek = nil

        let side: CGFloat = Bool.random() ? -1 : 1
        var targetWinID = -1
        var peekPos = CGPoint(x: side < 0 ? 18 : size.width - 18, y: rnd(size.height * 0.32, size.height * 0.72))

        if let win = order.first(where: { $0.rect.width > 180 && $0.rect.height > 140 }) {
            targetWinID = win.id
            let px = side < 0 ? max(16, win.rect.minX - 6) : min(size.width - 16, win.rect.maxX + 6)
            let py = min(size.height - 60, max(110, win.rect.midY + rnd(-60, 60)))
            peekPos = CGPoint(x: px, y: py)
        }

        let peek = SKNode()
        peek.position = peekPos
        peek.zPosition = 26

        let head = SKShapeNode(circleOfRadius: 12)
        head.fillColor = NSColor(calibratedRed: 0.99, green: 0.96, blue: 0.94, alpha: 1)
        head.strokeColor = NSColor(calibratedRed: 0.92, green: 0.30, blue: 0.36, alpha: 0.8)
        head.lineWidth = 1.5
        peek.addChild(head)

        let eyeL = SKShapeNode(circleOfRadius: 2.0); eyeL.fillColor = .black; eyeL.position = CGPoint(x: -4, y: 1)
        let eyeR = SKShapeNode(circleOfRadius: 2.0); eyeR.fillColor = .black; eyeR.position = CGPoint(x: 4, y: 1)
        peek.addChild(eyeL); peek.addChild(eyeR)

        let hat = SKLabelNode(text: "🎅"); hat.fontSize = 14; hat.position = CGPoint(x: 0, y: 9)
        peek.addChild(hat)

        peek.run(.repeatForever(.sequence([
            .moveBy(x: side * 5, y: 0, duration: 0.9),
            .moveBy(x: -side * 5, y: 0, duration: 0.9)
        ])))
        world.addChild(peek)

        interactive.hideSeek = InteractiveHub.HideSeekItem(node: peek, targetWinID: targetWinID, side: side, pos: peekPos)
        showSpeechBubble("捉迷藏开始！快找找我在哪 👀", at: CGPoint(x: size.width * 0.5, y: size.height - 76), duration: 2.8)
    }

    private func stepInteractivePets(_ dt: CGFloat) {
        // 1. 前后错层透视关系：迎面相遇时按清晰的前后景深稳稳错身走过，不反复蹦跶、不卡路
        for (idx, b) in buddies.enumerated() where draggedBuddy !== b && b.wallSide == 0 {
            b.root.zPosition = 9.0 + CGFloat(idx) * 0.08
            // 极微妙的前后景深纵坐标错位（0 ~ 3pt），擦肩而过时透视层次分明自然
            let depthOffset = CGFloat(idx % 3) * 1.4
            if !b.falling && b.ladderProgress < 0 {
                b.root.position.y = b.y + depthOffset
            }
        }

        // 2. 活跃砸雪球互动：仅在飘雪天气下，每隔几秒两只小人之间自动互砸雪球
        guard Cfg.interactivePetsEnabled, Cfg.weatherMode == .snow else { return }
        if t - interactive.lastBallChaseT > 5.5 && buddies.count >= 2 {
            if let thrower = buddies.first(where: { !$0.falling && $0.wallSide == 0 && t - $0.lastThrowT > 6.0 }),
               let target = buddies.first(where: { $0 !== thrower && !$0.falling && abs($0.x - thrower.x) > 85 && abs($0.x - thrower.x) < 420 }) {
                interactive.lastBallChaseT = t
                thrower.lastThrowT = t
                thrower.dir = target.x >= thrower.x ? 1 : -1
                thrower.root.xScale = thrower.dir
                buddyTossSnowball(thrower, towardX: target.x)
            }
        }
        if t - interactive.lastBallChaseT > 3.2 {
            for ball in balls where !ball.dragging && ball.below == nil && above(ball) == nil {
                if let b = buddies.first(where: { !$0.falling && $0.wallSide == 0 && hypot($0.x - ball.x, $0.y - ball.y) < 42 }) {
                    interactive.lastBallChaseT = t
                    let kickDir: CGFloat = (ball.x >= b.x) ? 1 : -1
                    ball.drop(vel: CGVector(dx: kickDir * rnd(160, 260), dy: rnd(150, 240)), keepStack: false, burst: false)
                    b.vy = 150; b.falling = true
                    spawnBurstParticles(at: CGPoint(x: b.x, y: b.y + 28), hearts: false)
                    let msg = b.kind == .gingerbread ? "接招！姜饼雪球！❄️" : "接我一记雪球！⛄"
                    showSpeechBubble(msg, at: CGPoint(x: b.x, y: b.y + 56), duration: 2.0)
                    break
                }
            }
        }
    }
}
