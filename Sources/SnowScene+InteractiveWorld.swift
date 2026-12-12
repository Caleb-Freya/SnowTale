import Cocoa
import SpriteKit

// MARK: - 精致高空缆车（窗口边缘→边缘，高位滑向低位渐隐）、手动铲雪车、窗口冰柱、接空投连击

extension SnowScene {
    // MARK: 1. 童话南瓜车彩灯缆车（只在窗口外部空白天空连线，高窗口边缘 -> 低窗口外部边缘，高位滑向低位渐隐）
    func stepWindowCableCar(_ dt: CGFloat) {
        guard Cfg.cableCarEnabled, !hasFullscreenApp else {
            interactive.cableRoot?.removeFromParent()
            interactive.cableRoot = nil
            interactive.cableBulbs.removeAll()
            return
        }
        let wins = order.filter { $0.rect.width > 160 && $0.rect.height > 120 }

        func pointInsideAnyWindow(_ pt: CGPoint) -> Bool {
            for w in wins {
                let inner = w.rect.insetBy(dx: 5, dy: 5)
                if inner.contains(pt) { return true }
            }
            return false
        }

        func curveClearOfWindows(_ p0: CGPoint, _ ctrl: CGPoint, _ p1: CGPoint) -> Bool {
            for u in [0.18, 0.35, 0.52, 0.68, 0.84] as [CGFloat] {
                let omt = 1 - u
                let x = omt * omt * p0.x + 2 * omt * u * ctrl.x + u * u * p1.x
                let y = omt * omt * p0.y + 2 * omt * u * ctrl.y + u * u * p1.y
                if pointInsideAnyWindow(CGPoint(x: x, y: y)) { return false }
            }
            return true
        }

        var highPt: CGPoint?
        var lowPt: CGPoint?
        var ctrlPt: CGPoint?

        outer: for i in 0..<wins.count {
            let a = wins[i].rect
            for j in (i + 1)..<wins.count {
                let b = wins[j].rect
                let (hi, lo) = a.maxY >= b.maxY ? (a, b) : (b, a)
                let dy = hi.maxY - lo.maxY
                guard dy > 50 && dy < size.height * 0.65 else { continue }

                var candidates: [(CGPoint, CGPoint)] = []
                // 情况 A：两窗口水平完全分开，连接彼此靠近的外边缘顶角
                if hi.maxX < lo.minX - 45 {
                    candidates.append((CGPoint(x: hi.maxX, y: hi.maxY + 2), CGPoint(x: lo.minX, y: lo.maxY + 2)))
                } else if lo.maxX < hi.minX - 45 {
                    candidates.append((CGPoint(x: hi.minX, y: hi.maxY + 2), CGPoint(x: lo.maxX, y: lo.maxY + 2)))
                } else {
                    // 情况 B：水平有重叠，只能从高窗口外侧角连向低窗口探出高窗口之外的外缘！
                    if lo.minX < hi.minX - 55 {
                        candidates.append((CGPoint(x: hi.minX, y: hi.maxY + 2), CGPoint(x: lo.minX + 12, y: lo.maxY + 2)))
                    }
                    if lo.maxX > hi.maxX + 55 {
                        candidates.append((CGPoint(x: hi.maxX, y: hi.maxY + 2), CGPoint(x: lo.maxX - 12, y: lo.maxY + 2)))
                    }
                }

                for (p0, p1) in candidates {
                    let dist = hypot(p0.x - p1.x, p0.y - p1.y)
                    guard dist > 95 && dist < size.width * 0.72 else { continue }
                    let ctrl = CGPoint(x: (p0.x + p1.x) * 0.5, y: (p0.y + p1.y) * 0.5 - min(28, dist * 0.12))
                    if curveClearOfWindows(p0, ctrl, p1) {
                        highPt = p0; lowPt = p1; ctrlPt = ctrl
                        break outer
                    }
                }
            }
        }

        guard let pHigh = highPt, let pLow = lowPt, let mid = ctrlPt else {
            interactive.cableRoot?.isHidden = true
            return
        }

        if interactive.cableRoot == nil {
            let root = SKNode(); root.zPosition = 14

            let ropeShadow = SKShapeNode()
            ropeShadow.strokeColor = NSColor(calibratedRed: 0.10, green: 0.12, blue: 0.18, alpha: 0.32)
            ropeShadow.lineWidth = 2.4
            root.addChild(ropeShadow)

            let rope = SKShapeNode()
            rope.strokeColor = NSColor(calibratedRed: 0.09, green: 0.24, blue: 0.14, alpha: 0.92)
            rope.lineWidth = 1.45
            rope.lineCap = .round
            root.addChild(rope)

            let bulbsRoot = SKNode()
            bulbsRoot.zPosition = 1.0
            root.addChild(bulbsRoot)

            let car = makeAlpineGondolaNode()
            car.zPosition = 2.0
            root.addChild(car)

            world.addChild(root)
            interactive.cableRoot = root
            interactive.cableRope = rope
            interactive.cableRopeShadow = ropeShadow
            interactive.cableBulbsRoot = bulbsRoot
            interactive.cableCar = car
            interactive.cableProg = 0.0
            interactive.cableCooldown = 0.0
        }
        interactive.cableRoot?.isHidden = false

        let path = CGMutablePath()
        path.move(to: pHigh)
        path.addQuadCurve(to: pLow, control: mid)
        interactive.cableRope?.path = path
        interactive.cableRopeShadow?.path = path
        interactive.cableRopeShadow?.position = CGPoint(x: 0, y: -1.5)

        // 1:1 复刻原作者松针线彩灯（鎏金灯头 + 径向柔光晕 + 水滴玻璃灯泡 + 白色高光点，随配色与闪烁速度同步）
        let key = "\(Int(pHigh.x)),\(Int(pHigh.y))-\(Int(pLow.x)),\(Int(pLow.y))"
        if key != interactive.lastCableKey || Cfg.garlandPreset != interactive.lastCablePreset {
            interactive.lastCableKey = key
            interactive.lastCablePreset = Cfg.garlandPreset
            interactive.cableBulbsRoot?.removeAllChildren()
            interactive.cableBulbs.removeAll()
            if let bTex = bulbTex {
                let dist = hypot(pHigh.x - pLow.x, pHigh.y - pLow.y)
                let count = max(4, min(16, Int(dist / 28)))
                let palette = SnowScene.garlandPalettes[max(0, min(SnowScene.garlandPalettes.count - 1, Cfg.garlandPreset))]
                for k in 1..<count {
                    let u = CGFloat(k) / CGFloat(count)
                    let omt = 1 - u
                    let bx = omt * omt * pHigh.x + 2 * omt * u * mid.x + u * u * pLow.x
                    let by = omt * omt * pHigh.y + 2 * omt * u * mid.y + u * u * pLow.y
                    let col = palette[k % palette.count]

                    let pivot = SKNode()
                    pivot.position = CGPoint(x: bx, y: by)
                    pivot.zPosition = 0.8
                    interactive.cableBulbsRoot?.addChild(pivot)

                    let cap = SKShapeNode(rectOf: CGSize(width: 2.8, height: 2.4), cornerRadius: 0.8)
                    cap.fillColor = NSColor(calibratedRed: 0.78, green: 0.66, blue: 0.34, alpha: 0.95)
                    cap.strokeColor = .clear
                    cap.position = CGPoint(x: 0, y: -1.5)
                    cap.zPosition = 0.2
                    pivot.addChild(cap)

                    let glow = SKSpriteNode(texture: bTex)
                    glow.size = CGSize(width: 22, height: 22)
                    glow.color = col
                    glow.colorBlendFactor = 1.0
                    glow.blendMode = .add
                    glow.alpha = 0.72
                    glow.position = CGPoint(x: 0, y: -5.2)
                    glow.zPosition = 0.4
                    pivot.addChild(glow)

                    let bulb = SKShapeNode(ellipseOf: CGSize(width: 4.8, height: 6.8))
                    bulb.fillColor = col.blended(withFraction: 0.28, of: .white) ?? col
                    bulb.strokeColor = col.withAlphaComponent(0.65)
                    bulb.lineWidth = 0.5
                    bulb.position = CGPoint(x: 0, y: -5.5)
                    bulb.zPosition = 0.8
                    pivot.addChild(bulb)

                    let spec = SKShapeNode(circleOfRadius: 0.95)
                    spec.fillColor = NSColor(white: 1.0, alpha: 0.88)
                    spec.strokeColor = .clear
                    spec.position = CGPoint(x: -0.8, y: -4.2)
                    spec.zPosition = 1.0
                    pivot.addChild(spec)

                    interactive.cableBulbs.append(GarlandBulb(pivot: pivot, sprite: glow, core: bulb, baseColor: col, phase: CGFloat(k) * 0.85))
                }
            }
        }
        let freq = 1.2 + Cfg.garlandTwinkle * 7.8
        let amp = 0.22 + Cfg.garlandTwinkle * 0.65
        for b in interactive.cableBulbs {
            let wave = 0.5 + 0.5 * sin(t * freq + b.phase)
            let bright = (1.0 - amp) + amp * wave
            b.sprite.alpha = min(1.0, 0.38 + bright * 0.55)
            b.core.alpha = min(1.0, 0.62 + bright * 0.38)
        }

        // 单向从高位滑向低位，到低位渐渐淡出，停顿 2.2 秒后再从高位渐现出发
        if interactive.cableCooldown > 0 {
            interactive.cableCooldown -= dt
            interactive.cableCar?.alpha = 0
            return
        }
        interactive.cableProg += dt * 0.105
        if interactive.cableProg >= 1.0 {
            interactive.cableProg = 0.0
            interactive.cableCooldown = 2.2
            interactive.cableCar?.alpha = 0
            return
        }

        let u = interactive.cableProg
        let omt = 1 - u
        let cx = omt * omt * pHigh.x + 2 * omt * u * mid.x + u * u * pLow.x
        let cy = omt * omt * pHigh.y + 2 * omt * u * mid.y + u * u * pLow.y
        interactive.cableCar?.position = CGPoint(x: cx, y: cy)

        let alpha: CGFloat
        if u < 0.12 {
            alpha = u / 0.12
        } else if u > 0.70 {
            alpha = max(0, (1.0 - u) / 0.30)
        } else {
            alpha = 1.0
        }
        interactive.cableCar?.alpha = alpha
        interactive.cableCar?.zRotation = sin(t * 2.5) * 0.055
    }

    /// 精绘圣诞缆车吊厢（优先使用新版圣诞缆车原画，双滑轮严丝合缝挂在彩灯缆绳上）
    private func makeAlpineGondolaNode() -> SKNode {
        if let gTex = SnowScene.loadFestiveTexture("gondola.png") {
            let car = SKNode()
            let targetH: CGFloat = 52
            let ratio = gTex.size().width / max(1, gTex.size().height)
            let sp = SKSpriteNode(texture: gTex, size: CGSize(width: targetH * ratio, height: targetH))
            sp.anchorPoint = CGPoint(x: 0.5, y: 0.95)
            sp.position = CGPoint(x: 0, y: 2)
            car.addChild(sp)
            return car
        }
        let car = SKNode()

        let bar = SKShapeNode(rectOf: CGSize(width: 14, height: 2.2), cornerRadius: 1)
        bar.fillColor = NSColor(calibratedRed: 0.78, green: 0.74, blue: 0.66, alpha: 1)
        bar.strokeColor = .clear
        car.addChild(bar)
        for wx in [-5.0, 5.0] as [CGFloat] {
            let wheel = SKShapeNode(circleOfRadius: 2.3)
            wheel.fillColor = NSColor(calibratedRed: 0.35, green: 0.32, blue: 0.30, alpha: 1)
            wheel.strokeColor = NSColor(calibratedRed: 0.95, green: 0.84, blue: 0.56, alpha: 0.9)
            wheel.lineWidth = 0.8
            wheel.position = CGPoint(x: wx, y: 0.5)
            car.addChild(wheel)
        }

        let arm = SKShapeNode(rectOf: CGSize(width: 2.0, height: 11))
        arm.fillColor = NSColor(calibratedRed: 0.72, green: 0.66, blue: 0.56, alpha: 1)
        arm.strokeColor = .clear
        arm.position = CGPoint(x: 0, y: -6)
        car.addChild(arm)

        let body = SKShapeNode(rectOf: CGSize(width: 32, height: 22), cornerRadius: 5.5)
        body.fillColor = NSColor(calibratedRed: 0.74, green: 0.16, blue: 0.20, alpha: 0.96)
        body.strokeColor = NSColor(calibratedRed: 0.96, green: 0.82, blue: 0.48, alpha: 0.92)
        body.lineWidth = 1.2
        body.position = CGPoint(x: 0, y: -22)
        car.addChild(body)

        let trim = SKShapeNode(rectOf: CGSize(width: 31, height: 2.0))
        trim.fillColor = NSColor(calibratedRed: 0.98, green: 0.84, blue: 0.44, alpha: 0.95)
        trim.strokeColor = .clear
        trim.position = CGPoint(x: 0, y: -25.5)
        car.addChild(trim)

        let snowCap = SKShapeNode(ellipseOf: CGSize(width: 30, height: 6.5))
        snowCap.fillColor = NSColor(calibratedRed: 0.97, green: 0.98, blue: 1.0, alpha: 0.95)
        snowCap.strokeColor = .clear
        snowCap.position = CGPoint(x: 0, y: -11.5)
        car.addChild(snowCap)

        for wx in [-7.2, 7.2] as [CGFloat] {
            let winGlow = SKShapeNode(rectOf: CGSize(width: 10.5, height: 9.5), cornerRadius: 2.4)
            winGlow.fillColor = NSColor(calibratedRed: 1.0, green: 0.88, blue: 0.52, alpha: 0.92)
            winGlow.strokeColor = NSColor(calibratedRed: 0.46, green: 0.22, blue: 0.14, alpha: 0.85)
            winGlow.lineWidth = 0.9
            winGlow.glowWidth = 2.2
            winGlow.position = CGPoint(x: wx, y: -19.5)
            car.addChild(winGlow)
        }

        let bulbCols: [NSColor] = [
            NSColor(calibratedRed: 1.0, green: 0.84, blue: 0.34, alpha: 1),
            NSColor(calibratedRed: 0.34, green: 0.90, blue: 0.56, alpha: 1),
            NSColor(calibratedRed: 1.0, green: 0.84, blue: 0.34, alpha: 1)
        ]
        for (idx, bx) in ([-9.0, 0.0, 9.0] as [CGFloat]).enumerated() {
            let bulb = SKShapeNode(circleOfRadius: 1.7)
            bulb.fillColor = bulbCols[idx]
            bulb.strokeColor = .clear
            bulb.glowWidth = 2.2
            bulb.position = CGPoint(x: bx, y: -33.5)
            car.addChild(bulb)
        }

        return car
    }

    // MARK: 2. 亲自开铲雪车
    func tryToggleManualPlow(at m: CGPoint) -> Bool {
        guard Cfg.manualPlowEnabled, cleanupActive else { return false }
        for (idx, sw) in sweepers.enumerated() {
            if hypot(m.x - sw.node.position.x, m.y - (sw.node.position.y + 14)) < 46 {
                if interactive.manualPlowIndex == idx {
                    interactive.manualPlowIndex = nil
                    showSpeechBubble("恢复自动驾驶 🚜", at: CGPoint(x: m.x, y: m.y + 34), duration: 1.8)
                } else {
                    interactive.manualPlowIndex = idx
                    showSpeechBubble("已接管铲雪车！鼠标领路 🚗", at: CGPoint(x: m.x, y: m.y + 34), duration: 2.3)
                }
                return true
            }
        }
        return false
    }

    func stepManualPlow(_ dt: CGFloat) {
        guard let idx = interactive.manualPlowIndex else { return }
        guard cleanupActive, sweepers.indices.contains(idx) else {
            interactive.manualPlowIndex = nil
            return
        }
        let m = NSEvent.mouseLocation
        let dx = m.x - sweepers[idx].node.position.x
        let targetSpeed = max(-240, min(320, dx * 2.4))
        sweepers[idx].speed += (targetSpeed - sweepers[idx].speed) * min(1, dt * 8)
    }

    // MARK: 3. 接圣诞老人空投连击（连中 5 个触发金色礼盒雨）
    func noteGiftCaught(at pos: CGPoint) {
        guard Cfg.miniGamesEnabled else { return }
        if t - interactive.lastGiftCatchT < 12.0 {
            interactive.giftCatchCombo += 1
        } else {
            interactive.giftCatchCombo = 1
        }
        interactive.lastGiftCatchT = t
        if interactive.giftCatchCombo >= 5 {
            interactive.giftCatchCombo = 0
            spawnBurstParticles(at: CGPoint(x: pos.x, y: pos.y + 50), hearts: true)
            showSpeechBubble("✨ 连接 5 个！金色礼盒雨降临！🎁", at: CGPoint(x: size.width * 0.5, y: size.height - 90), duration: 3.0)
            for k in 0..<6 {
                let (box, halfH) = makeChristmasGiftBox(style: k % 4)
                box.position = CGPoint(x: rnd(size.width * 0.15, size.width * 0.85), y: size.height - 30 - CGFloat(k) * 18)
                box.zPosition = 11
                world.addChild(box)
                droppedGifts.append(DroppedGift(node: box, vel: CGVector(dx: rnd(-40, 40), dy: -rnd(60, 120)), rotVel: rnd(-2, 2), halfH: halfH, waveID: santaFlightCount))
            }
        } else if interactive.giftCatchCombo >= 2 {
            showSpeechBubble("空投连击 x\(interactive.giftCatchCombo) 🎁", at: CGPoint(x: pos.x, y: pos.y + 34), duration: 1.5)
        }
    }
}
