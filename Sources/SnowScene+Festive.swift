import Cocoa
import SpriteKit

extension SnowScene {
    // MARK: Garlands (top fairy lights)

    static let garlandPalettes: [[NSColor]] = [
        // 0 经典（暖夜圣诞：正红 / 暖金 / 冬青绿 / 烛光暖白）
        [NSColor(calibratedRed: 1.0, green: 0.24, blue: 0.22, alpha: 1),
         NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.28, alpha: 1),
         NSColor(calibratedRed: 0.24, green: 0.84, blue: 0.40, alpha: 1),
         NSColor(calibratedRed: 1.0, green: 0.90, blue: 0.68, alpha: 1)],
        // 1 暖光
        [NSColor(calibratedRed: 1.0, green: 0.86, blue: 0.56, alpha: 1),
         NSColor(calibratedRed: 1.0, green: 0.72, blue: 0.30, alpha: 1),
         NSColor(calibratedRed: 1.0, green: 0.93, blue: 0.78, alpha: 1)],
        // 2 冰晶
        [NSColor(calibratedRed: 0.62, green: 0.88, blue: 1.0, alpha: 1),
         NSColor(calibratedRed: 0.34, green: 0.70, blue: 1.0, alpha: 1),
         NSColor(calibratedRed: 0.94, green: 0.98, blue: 1.0, alpha: 1)],
        // 3 糖果
        [NSColor(calibratedRed: 1.0, green: 0.30, blue: 0.52, alpha: 1),
         NSColor(calibratedRed: 0.32, green: 0.92, blue: 0.72, alpha: 1),
         NSColor(calibratedRed: 1.0, green: 0.70, blue: 0.85, alpha: 1),
         NSColor(calibratedRed: 0.98, green: 0.96, blue: 1.0, alpha: 1)],
    ]

    func rebuildGarlands() {
        garlandRoot.removeAllChildren()
        garlandBulbs.removeAll()
        for entry in windowGarlands.values { entry.node.removeFromParent() }
        windowGarlands.removeAll()

        garlandRoot.isHidden = !Cfg.garlandsEnabled
        guard Cfg.garlandsEnabled, size.width > 120 else { return }

        // 紧贴系统顶部状态栏（菜单栏）正下方分界线挂一条横跨桌面顶部的精致长彩灯（垂坠弧度稍大，柔和优雅）
        let barBottomY = NSScreen.screens.first?.visibleFrame.maxY ?? (size.height - 28)
        let (barGarland, barBulbs) = makeWindowGarland(width: size.width + 20, sag: 18.0, swagTargetW: 148)
        barGarland.position = CGPoint(x: -10, y: barBottomY)
        barGarland.zPosition = 5.6
        garlandRoot.addChild(barGarland)
        garlandBulbs = barBulbs

        syncWindowGarlands()
    }

    func stepGarlands(_ dt: CGFloat) {
        guard Cfg.garlandsEnabled else { return }
        let freq = 1.2 + Cfg.garlandTwinkle * 7.8
        let amp = 0.22 + Cfg.garlandTwinkle * 0.65
        let musicBoost: CGFloat = HolidayPlayer.shared.isPlaying ? 1.45 : 1.0

        let m = NSEvent.mouseLocation
        let mdx = m.x - lastGarlandMouse.x
        let mMoved = hypot(mdx, m.y - lastGarlandMouse.y) > 1.5
        lastGarlandMouse = m

        func updateBulb(_ b: GarlandBulb) {
            if b.touchBoost > 0 { b.touchBoost = max(0, b.touchBoost - dt * 1.65) }
            if mMoved, t - b.lastTouchT > 0.35, let parent = b.pivot.parent {
                let wp = parent.convert(b.pivot.position, to: self)
                if hypot(m.x - wp.x, m.y - (wp.y - 4.5)) < 20 {
                    b.lastTouchT = t
                    b.touchBoost = 1.0
                    let swingDir: CGFloat = mdx >= 0 ? 1.0 : -1.0
                    b.pivot.removeAction(forKey: "touchSwing")
                    b.pivot.run(.sequence([
                        .rotate(toAngle: swingDir * 0.44, duration: 0.08),
                        .rotate(toAngle: -swingDir * 0.28, duration: 0.12),
                        .rotate(toAngle: swingDir * 0.14, duration: 0.11),
                        .rotate(toAngle: -swingDir * 0.05, duration: 0.10),
                        .rotate(toAngle: 0, duration: 0.09),
                    ]), withKey: "touchSwing")
                    // 从被触摸的彩灯处迸发 2 颗迷你光尘星星
                    for _ in 0..<2 {
                        let sp = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.3...2.2))
                        sp.fillColor = b.baseColor.blended(withFraction: 0.45, of: .white) ?? b.baseColor
                        sp.strokeColor = .clear
                        sp.glowWidth = 2.5
                        sp.position = CGPoint(x: wp.x, y: wp.y - 5)
                        sp.zPosition = 20
                        world.addChild(sp)
                        sp.run(.sequence([
                            .group([.moveBy(x: CGFloat.random(in: -18...18), y: CGFloat.random(in: -22...(-6)), duration: 0.55),
                                    .fadeOut(withDuration: 0.55), .scale(to: 0.2, duration: 0.55)]),
                            .removeFromParent()
                        ]))
                    }
                }
            }
            let s = 0.5 + 0.5 * sin(t * freq * musicBoost + b.phase)
            let glowA = max(0.18, min(1.0, (1.0 - amp) + amp * s + b.touchBoost * 0.65))
            b.sprite.alpha = glowA
            b.sprite.setScale(0.85 + 0.28 * s + b.touchBoost * 0.55)
            b.core.alpha = min(1.0, 0.55 + 0.45 * glowA + b.touchBoost * 0.35)
        }

        for b in garlandBulbs { updateBulb(b) }
        for entry in windowGarlands.values {
            for b in entry.bulbs { updateBulb(b) }
        }
    }

    /// 无论是否已授权辅助功能：当开启「Dock 放大震落积雪」时，光标划入 Dock 图标区域触发放大即立刻将全部 Dock 积雪、雪球与雪人震落！
    func stepDockHoverShake() {
        guard Cfg.dockHoverDropSnow, Cfg.snowOnDock, let p = dockPile, let dr = dockRect else {
            wasMouseInDock = false
            return
        }
        let m = NSEvent.mouseLocation
        // 光标进入 Dock 图标区（y 覆盖放大后上弹的图标高度，x 覆盖整个 Dock 宽度，排除正拖动雪球/伙伴/圣诞树）
        let inDock = (dragBall == nil && draggedBuddy == nil && draggedTree == nil)
            && m.y >= 0 && m.y <= dr.maxY + 18
            && m.x >= dr.minX && m.x <= dr.maxX
        let movedEnough = hypot(m.x - lastDockHoverMouse.x, m.y - lastDockHoverMouse.y) > 10
        if inDock && (!wasMouseInDock || (t - lastDockHoverShakeT > 0.45 && movedEnough)) {
            let hasSnow = p.h.contains(where: { $0 > 0.8 })
            let dockBalls = balls.filter { !$0.falling && !$0.dragging && base(of: $0).pile === p }
            if hasSnow || !dockBalls.isEmpty {
                lastDockHoverShakeT = t
                for b in dockBalls {
                    removeDecor(stackOf: b)
                    b.drop(vel: CGVector(dx: rnd(-120, 120), dy: rnd(140, 260)))
                }
                if hasSnow {
                    release(p, vel: CGVector(dx: rnd(-80, 80), dy: 215), id: SnowScene.dockID)
                    p.redraw()
                }
            }
        }
        if inDock { lastDockHoverMouse = m }
        wasMouseInDock = inDock
    }

    /// 为桌面顶部或应用窗口顶部边缘打造精致的圣诞彩灯串（深松绿弧线 + 鎏金灯座 + 水滴玻珠 + 高光点 + 径向辉光）
    func makeWindowGarland(width w: CGFloat, sag: CGFloat = 11.0, swagTargetW: CGFloat = 112) -> (SKNode, [GarlandBulb]) {
        let root = SKNode()
        root.zPosition = 5.4
        guard let bTex = bulbTex, w >= 110 else { return (root, []) }

        let inset: CGFloat = 14
        let span = max(40, w - inset * 2)
        let swags = max(2, Int((span / swagTargetW).rounded()))
        let stepW = span / CGFloat(swags)

        let wirePath = CGMutablePath()
        wirePath.move(to: CGPoint(x: inset, y: -1))
        for i in 0..<swags {
            let x0 = inset + CGFloat(i) * stepW
            let x1 = x0 + stepW
            wirePath.addQuadCurve(to: CGPoint(x: x1, y: -1), control: CGPoint(x: (x0 + x1) * 0.5, y: -1 - sag * 2))
        }
        let wire = SKShapeNode(path: wirePath)
        wire.strokeColor = NSColor(calibratedRed: 0.09, green: 0.24, blue: 0.14, alpha: 0.92)
        wire.lineWidth = 1.45
        wire.lineCap = .round
        wire.zPosition = 0
        root.addChild(wire)

        let palette = Self.garlandPalettes[max(0, min(Cfg.garlandPreset, Self.garlandPalettes.count - 1))]
        let bulbsPerSwag = 4
        var bulbs: [GarlandBulb] = []
        var idx = 0
        for i in 0..<swags {
            let x0 = inset + CGFloat(i) * stepW
            for k in 0..<bulbsPerSwag {
                let u = (CGFloat(k) + 0.5) / CGFloat(bulbsPerSwag)
                let x = x0 + u * stepW
                // 精确匹配二次贝塞尔曲线在 u 处的真实纵坐标，确保每个灯座严丝合缝挂在弧线上
                let y = -1 - 4 * u * (1 - u) * sag
                let col = palette[idx % palette.count]

                // 以灯座为支点的独立节点，支持光标划过时弹性钟摆摇晃
                let pivot = SKNode()
                pivot.position = CGPoint(x: x, y: y)
                pivot.zPosition = 0.8
                root.addChild(pivot)

                // 迷你鎏金灯头
                let cap = SKShapeNode(rectOf: CGSize(width: 2.8, height: 2.4), cornerRadius: 0.8)
                cap.fillColor = NSColor(calibratedRed: 0.78, green: 0.66, blue: 0.34, alpha: 0.95)
                cap.strokeColor = .clear
                cap.position = CGPoint(x: 0, y: -1.5)
                cap.zPosition = 0.2
                pivot.addChild(cap)

                // 径向柔和光晕
                let glow = SKSpriteNode(texture: bTex)
                glow.size = CGSize(width: 22, height: 22)
                glow.color = col
                glow.colorBlendFactor = 1.0
                glow.blendMode = .add
                glow.alpha = 0.72
                glow.position = CGPoint(x: 0, y: -5.2)
                glow.zPosition = 0.4
                pivot.addChild(glow)

                // 精致水滴形玻璃灯泡 + 白色高光点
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

                bulbs.append(GarlandBulb(pivot: pivot, sprite: glow, core: bulb, baseColor: col, phase: CGFloat(idx) * 0.85))
                idx += 1
            }
        }
        return (root, bulbs)
    }

    func syncWindowGarlands() {
        if !Cfg.garlandsEnabled {
            for entry in windowGarlands.values { entry.node.removeFromParent() }
            windowGarlands.removeAll()
            return
        }
        let activeIDs = Set(order.prefix(8).map { $0.id })
        for (id, entry) in windowGarlands where !activeIDs.contains(id) {
            entry.node.removeFromParent()
            windowGarlands.removeValue(forKey: id)
        }
        for item in order.prefix(8) {
            let r = item.rect
            if r.width < 120 || r.maxY > size.height - 16 {
                windowGarlands[item.id]?.node.isHidden = true
                continue
            }
            // 计算该窗口顶部彩灯带未被任何更靠前窗口遮挡的「可见区间」，只在没被遮挡的区段挂灯串：
            // 既不会横穿前台窗口穿模，又保证露在外面没被挡住的窗口顶边照样有漂亮灯串！
            let bandMinY = r.maxY - 24
            let bandMaxY = r.maxY + 2
            var spans: [(CGFloat, CGFloat)] = [(r.minX, r.maxX)]
            for front in order {
                if front.id == item.id { break }
                guard front.rect.maxY > bandMinY && front.rect.minY < bandMaxY else { continue }
                let cutL = front.rect.minX - 6
                let cutR = front.rect.maxX + 6
                var next: [(CGFloat, CGFloat)] = []
                for (a, b) in spans {
                    if cutR <= a || cutL >= b {
                        next.append((a, b))
                    } else {
                        if cutL > a { next.append((a, cutL)) }
                        if cutR < b { next.append((cutR, b)) }
                    }
                }
                spans = next
                if spans.isEmpty { break }
            }
            guard let best = spans.max(by: { ($0.1 - $0.0) < ($1.1 - $1.0) }),
                  (best.1 - best.0) >= 90 else {
                windowGarlands[item.id]?.node.isHidden = true
                continue
            }
            let visMinX = best.0
            let visW = best.1 - best.0
            if let existing = windowGarlands[item.id], abs(existing.width - visW) < 6 {
                existing.node.isHidden = false
                existing.node.position = CGPoint(x: visMinX, y: r.maxY)
            } else {
                windowGarlands[item.id]?.node.removeFromParent()
                let (node, bulbs) = makeWindowGarland(width: visW)
                node.position = CGPoint(x: visMinX, y: r.maxY)
                world.addChild(node)
                windowGarlands[item.id] = (node, visW, bulbs)
            }
        }
    }

    // MARK: 彩蛋动画：偶遇圣诞流星划过夜空

    func stepMeteor(_ dt: CGFloat) {
        meteorAcc -= dt
        guard meteorAcc <= 0, !Cfg.saveBattery else { return }
        meteorAcc = rnd(20, 36)

        let leftToRight = Bool.random()
        let startX = leftToRight ? rnd(size.width * 0.06, size.width * 0.48) : rnd(size.width * 0.52, size.width * 0.94)
        let startY = rnd(size.height * 0.70, size.height * 0.95)
        let dx: CGFloat = (leftToRight ? 1 : -1) * rnd(320, 500)
        let dy: CGFloat = -rnd(115, 195)

        let meteor = SKNode()
        meteor.position = CGPoint(x: startX, y: startY)
        meteor.zPosition = 18

        // 外层冰蓝极光拖尾 + 内层亮白流星核尾
        let tail = CGMutablePath()
        tail.move(to: .zero)
        tail.addLine(to: CGPoint(x: -dx * 0.36, y: -dy * 0.36))
        let tailGlow = SKShapeNode(path: tail)
        tailGlow.strokeColor = NSColor(calibratedRed: 0.58, green: 0.88, blue: 1.0, alpha: 0.72)
        tailGlow.lineWidth = 4.6
        tailGlow.glowWidth = 5.0
        tailGlow.lineCap = .round
        meteor.addChild(tailGlow)

        let tailCore = SKShapeNode(path: tail)
        tailCore.strokeColor = NSColor(calibratedRed: 1.0, green: 0.98, blue: 0.86, alpha: 0.92)
        tailCore.lineWidth = 2.0
        tailCore.lineCap = .round
        tailCore.zPosition = 1
        meteor.addChild(tailCore)

        let head = SKShapeNode(circleOfRadius: 4.2)
        head.fillColor = NSColor(calibratedRed: 1.0, green: 0.96, blue: 0.72, alpha: 1)
        head.strokeColor = .clear
        head.glowWidth = 8.5
        head.zPosition = 2
        meteor.addChild(head)

        world.addChild(meteor)
        let move = SKAction.moveBy(x: dx, y: dy, duration: 1.05)
        move.timingMode = .easeOut
        let trailDust = SKAction.repeat(.sequence([
            .wait(forDuration: 0.06),
            .run { [weak self, weak meteor] in
                guard let self = self, let m = meteor else { return }
                let sp = SKShapeNode(circleOfRadius: rnd(1.4, 2.8))
                sp.fillColor = Bool.random() ? NSColor(calibratedRed: 1.0, green: 0.92, blue: 0.56, alpha: 0.95) : .white
                sp.strokeColor = .clear; sp.glowWidth = 2.5
                sp.position = CGPoint(x: m.position.x + rnd(-4, 4), y: m.position.y + rnd(-4, 4))
                sp.zPosition = 17
                self.world.addChild(sp)
                sp.run(.sequence([.group([.fadeOut(withDuration: 0.5), .scale(to: 0.2, duration: 0.5)]), .removeFromParent()]))
            }
        ]), count: 14)
        meteor.run(.sequence([.group([move, trailDust, .sequence([.wait(forDuration: 0.45), .fadeOut(withDuration: 0.60)])]), .removeFromParent()]))
    }

    // MARK: 圣诞树装饰（Dock / 屏幕底部）

    func setChristmasTrees(_ on: Bool, placement: Int) {
        Cfg.christmasTreesEnabled = on
        Cfg.christmasTreePlacement = placement
        rebuildTrees()
    }

    func rebuildTrees() {
        treeRoot.removeAllChildren()
        trees.removeAll()
        treeRoot.isHidden = !Cfg.christmasTreesEnabled
        guard Cfg.christmasTreesEnabled, size.width > 200 else { return }

        let mode = Cfg.christmasTreePlacement   // 0: 仅 Dock, 1: 仅屏幕底部, 2: Dock + 底部
        if (mode == 0 || mode == 2), let dr = dockRect, dr.width > 120 {
            let topY = dr.maxY + Cfg.dockTopOffset - 1
            for (frac, phase) in [(CGFloat(0.03), 0.0), (CGFloat(0.97), 1.7)] {
                let x = dr.minX + max(20, min(dr.width - 20, dr.width * frac))
                let node = makeChristmasTree(scale: 1.36, phase: phase)
                node.position = CGPoint(x: x, y: topY)
                treeRoot.addChild(node)
                trees.append(ChristmasTree(node: node, onDock: true, anchorFrac: frac, baseScale: 1.36, x: x, y: topY))
            }
        }
        if mode == 1 || mode == 2 {
            let leftMargin: CGFloat = min(92, size.width * 0.12)
            let leftX = dockRect.map { max(46, min(leftMargin, $0.minX - 48)) } ?? leftMargin
            let rightX = dockRect.map { min(size.width - 46, max(size.width - leftMargin, $0.maxX + 48)) } ?? (size.width - leftMargin)
            for (x, frac, phase) in [(leftX, leftX / max(1, size.width), 0.8), (rightX, rightX / max(1, size.width), 2.5)] {
                let node = makeChristmasTree(scale: 1.62, phase: phase)
                node.position = CGPoint(x: x, y: 2)
                treeRoot.addChild(node)
                trees.append(ChristmasTree(node: node, onDock: false, anchorFrac: frac, baseScale: 1.62, x: x, y: 2))
            }
        }
        rebuildTreePhotoOrnaments()
    }

    /// Dock 尺寸随鼠标放大变化时，仅更新目标坐标让现有圣诞树丝滑插值跟随（不销毁重建、不卡顿跳变）
    func syncTreeTargets() {
        guard Cfg.christmasTreesEnabled else { return }
        if trees.isEmpty { rebuildTrees(); return }
        let dr = dockRect
        for tr in trees where !tr.falling && !tr.removing {
            if tr.onDock, let dr = dr, dr.width > 80 {
                let inset: CGFloat = 12
                let usable = max(10, dr.width - inset * 2)
                tr.targetX = dr.minX + inset + usable * tr.anchorFrac
                tr.targetY = dr.maxY + Cfg.dockTopOffset - 1
            } else if !tr.onDock {
                tr.targetY = 2
                tr.targetX = max(36, min(size.width - 36, size.width * tr.anchorFrac))
            }
        }
    }

    func addExtraTree() {
        Cfg.christmasTreesEnabled = true
        treeRoot.isHidden = false
        let wantDock = (Cfg.christmasTreePlacement == 0 || (Cfg.christmasTreePlacement == 2 && Bool.random())) && dockRect != nil
        let tr: ChristmasTree
        if wantDock, let dr = dockRect, dr.width > 120 {
            let frac = CGFloat.random(in: 0.14...0.86)
            let inset: CGFloat = 12
            let x = dr.minX + inset + max(10, dr.width - inset * 2) * frac
            let y = dr.maxY + Cfg.dockTopOffset - 1
            let node = makeChristmasTree(scale: 1.16, phase: Double.random(in: 0...2.5))
            node.position = CGPoint(x: x, y: y)
            node.setScale(0.1)
            treeRoot.addChild(node)
            tr = ChristmasTree(node: node, onDock: true, anchorFrac: frac, baseScale: 1.16, x: x, y: y)
        } else {
            let sideLeft = Bool.random()
            let x: CGFloat
            if let dr = dockRect {
                x = sideLeft ? rnd(36, max(54, min(140, dr.minX - 24)))
                             : rnd(min(size.width - 54, max(size.width - 140, dr.maxX + 24)), size.width - 36)
            } else {
                x = rnd(50, max(70, size.width - 50))
            }
            let node = makeChristmasTree(scale: 1.40, phase: Double.random(in: 0...2.5))
            node.position = CGPoint(x: x, y: 2)
            node.setScale(0.1)
            treeRoot.addChild(node)
            tr = ChristmasTree(node: node, onDock: false, anchorFrac: x / max(1, size.width), baseScale: 1.40, x: x, y: 2)
        }
        tr.currentScale = 0.1
        trees.append(tr)
        spawnBurstParticles(at: CGPoint(x: tr.targetX, y: tr.targetY + 36), hearts: true)
    }

    func clearTreesOneByOne() {
        let targets = trees.filter { !$0.removing }
        guard !targets.isEmpty else { return }
        for (idx, tr) in targets.enumerated() {
            tr.removing = true
            let delay = Double(idx) * 0.18
            tr.node.run(.sequence([
                .wait(forDuration: delay),
                .run { [weak self] in
                    self?.spawnBurstParticles(at: CGPoint(x: tr.node.position.x, y: tr.node.position.y + 34), hearts: true)
                },
                .group([
                    .scale(to: 0.05, duration: 0.24),
                    .rotate(byAngle: 0.55, duration: 0.24),
                    .fadeOut(withDuration: 0.24),
                ]),
                .removeFromParent(),
                .run { [weak self] in
                    self?.trees.removeAll { $0 === tr }
                }
            ]))
        }
    }

    func treeAt(_ m: CGPoint) -> ChristmasTree? {
        guard Cfg.christmasTreesEnabled else { return nil }
        for tr in trees.reversed() where !tr.removing && !tr.falling {
            let p = tr.node.position
            let h = 76 * tr.currentScale
            let hw = 28 * tr.currentScale
            if abs(m.x - p.x) <= hw && m.y >= p.y && m.y <= p.y + h {
                return tr
            }
        }
        return nil
    }

    func triggerTreeTap(_ tr: ChristmasTree) {
        tr.node.run(.sequence([
            .rotate(toAngle: 0.11, duration: 0.08),
            .rotate(toAngle: -0.11, duration: 0.10),
            .rotate(toAngle: 0.06, duration: 0.08),
            .rotate(toAngle: 0, duration: 0.08),
        ]))
        let top = CGPoint(x: tr.node.position.x, y: tr.node.position.y + 46 * tr.currentScale)
        spawnBurstParticles(at: top, hearts: true)
        for _ in 0..<8 {
            spawnClump(at: CGPoint(x: tr.node.position.x + rnd(-16, 16), y: tr.node.position.y + rnd(18, 52) * tr.currentScale),
                       vel: CGVector(dx: rnd(-85, 85), dy: rnd(45, 130)),
                       sourceID: SnowScene.dockID, discardOnLanding: true)
        }
        // 原创三连点圣诞树彩蛋：释放「星愿极光光环 + 漫天金星雪暴」
        if t - tr.lastTapTime < 2.4 { tr.tapCombo += 1 } else { tr.tapCombo = 1 }
        tr.lastTapTime = t
        if tr.tapCombo >= 3 {
            tr.tapCombo = 0
            let ring = SKShapeNode(circleOfRadius: 16)
            ring.position = top
            ring.strokeColor = NSColor(calibratedRed: 0.36, green: 0.96, blue: 0.78, alpha: 0.88)
            ring.fillColor = .clear
            ring.lineWidth = 3.0
            ring.glowWidth = 6.0
            ring.zPosition = 20
            addChild(ring)
            ring.run(.sequence([.group([.scale(to: 5.5, duration: 0.85), .fadeOut(withDuration: 0.85)]), .removeFromParent()]))
            for _ in 0..<18 {
                spawnBurstParticles(at: CGPoint(x: top.x + rnd(-26, 26), y: top.y + rnd(-10, 26)), hearts: false)
            }
            if Cfg.jingle { Jingle.shared.playSantaArrival() }
        }
    }

    /// 卡通伙伴将小礼盒挂到圣诞树上：单轮礼物掉落每棵树最多挂 3 个，需三轮掉落才能挂满 9 个达到更高上限后缤纷掉落并缩回原尺寸
    func canTreeAcceptGift(_ tr: ChristmasTree, waveID: Int) -> Bool {
        guard !tr.falling, !tr.removing else { return false }
        if waveID > 0 && tr.lastWaveID == waveID && tr.hungInWave >= 3 { return false }
        return tr.giftsHung.count < 9
    }

    func hangGiftOnTree(_ tr: ChristmasTree, style: Int, waveID: Int = 0) {
        if waveID > 0 {
            if tr.lastWaveID != waveID {
                tr.lastWaveID = waveID
                tr.hungInWave = 1
            } else {
                tr.hungInWave += 1
            }
        }
        let slots: [CGPoint] = [
            CGPoint(x: -14, y: 20),
            CGPoint(x: 13,  y: 23),
            CGPoint(x: 0,   y: 28),
            CGPoint(x: -11, y: 36),
            CGPoint(x: 11,  y: 40),
            CGPoint(x: -6,  y: 48),
            CGPoint(x: 7,   y: 52),
            CGPoint(x: -3,  y: 58),
            CGPoint(x: 4,   y: 63),
        ]
        let slot = slots[tr.giftsHung.count % slots.count]
        let (miniGift, _) = makeChristmasGiftBox(style: style)
        miniGift.setScale(0.54)
        miniGift.position = slot
        miniGift.zPosition = 2.8
        tr.node.addChild(miniGift)
        miniGift.run(.sequence([.scale(to: 0.72, duration: 0.12), .scale(to: 0.54, duration: 0.12)]))
        tr.giftsHung.append(miniGift)

        tr.targetScale = min(tr.baseScale * 1.50, tr.baseScale * (1.0 + CGFloat(tr.giftsHung.count) * 0.09))
        triggerTreeTap(tr)

        // 达到更高上限高度（挂满 9 个礼物，需三轮圣诞老人掉礼）：礼盒华丽抖落并带掉落特效，圣诞树随后缩小复原
        if tr.giftsHung.count >= 9 {
            let treeWorldPos = tr.node.position
            let sc = tr.currentScale
            let hungCopy = tr.giftsHung
            tr.giftsHung.removeAll()
            tr.hungInWave = 0
            tr.node.run(.sequence([
                .wait(forDuration: 0.65),
                .run { [weak self] in
                    guard let self = self else { return }
                    self.spawnBurstParticles(at: CGPoint(x: treeWorldPos.x, y: treeWorldPos.y + 62 * sc), hearts: true)
                    for (idx, gNode) in hungCopy.enumerated() {
                        let wp = CGPoint(x: treeWorldPos.x + gNode.position.x * sc,
                                         y: treeWorldPos.y + gNode.position.y * sc)
                        gNode.removeFromParent()
                        let (fallingBox, halfH) = self.makeChristmasGiftBox(style: idx)
                        fallingBox.setScale(0.76)
                        fallingBox.position = wp
                        fallingBox.zPosition = 8.0
                        self.world.addChild(fallingBox)
                        let dg = DroppedGift(
                            node: fallingBox,
                            vel: CGVector(dx: rnd(-95, 95), dy: rnd(90, 175)),
                            rotVel: rnd(-4.5, 4.5),
                            halfH: halfH * 0.76,
                            waveID: 0
                        )
                        self.droppedGifts.append(dg)
                    }
                    tr.targetScale = tr.baseScale
                }
            ]))
        }
    }

    func pushTreeOffDock(_ tr: ChristmasTree, dir: CGFloat) {
        guard tr.onDock, !tr.falling, !tr.removing else { return }
        tr.onDock = false
        tr.falling = true
        tr.vx = dir * rnd(110, 175)
        tr.vy = rnd(140, 210)
        tr.rotVel = -dir * rnd(2.2, 3.6)
        spawnBurstParticles(at: CGPoint(x: tr.node.position.x, y: tr.node.position.y + 30), hearts: false)
    }

    func stepTrees(_ dt: CGFloat) {
        let posBlend = 1 - pow(0.0004, dt)
        let scaleBlend = 1 - pow(0.003, dt)
        for tr in trees where !tr.removing {
            if tr === draggedTree { continue }
            if tr.falling {
                let prevY = tr.node.position.y
                tr.vy -= Cfg.gravity * 0.65 * dt
                var p = tr.node.position
                p.x += tr.vx * dt
                p.y += tr.vy * dt
                tr.node.zRotation += tr.rotVel * dt

                var landedOnPile: Pile? = nil
                if tr.vy < 0 {
                    if let d = dockPile, d.width > 80,
                       p.x >= d.minX + 12 && p.x <= d.minX + d.width - 12 && prevY >= d.topY - 4 && p.y <= d.topY - 1 {
                        tr.onDock = true
                        tr.windowPile = nil
                        let inset: CGFloat = 12
                        let usable = max(10, d.width - inset * 2)
                        tr.anchorFrac = max(0, min(1, (p.x - (d.minX + inset)) / usable))
                        tr.baseScale = 1.36
                        tr.targetScale = min(tr.baseScale * 1.50, tr.baseScale * (1.0 + CGFloat(tr.giftsHung.count) * 0.09))
                        tr.targetX = p.x
                        tr.targetY = d.topY + Cfg.dockTopOffset - 1
                        p.y = tr.targetY
                        landedOnPile = d
                    } else {
                        for item in order {
                            guard let wp = piles[item.id], wp.width > 70,
                                  p.x >= wp.minX + 16 && p.x <= wp.minX + wp.width - 16,
                                  let c = wp.col(at: p.x), !wp.occ[c],
                                  prevY >= wp.topY - 4 && p.y <= wp.topY - 1 else { continue }
                            tr.onDock = false
                            tr.windowPile = wp
                            tr.windowOffsetX = p.x - wp.minX
                            tr.baseScale = 1.16
                            tr.targetScale = min(tr.baseScale * 1.50, tr.baseScale * (1.0 + CGFloat(tr.giftsHung.count) * 0.09))
                            tr.targetX = p.x
                            tr.targetY = wp.topY - 1
                            p.y = tr.targetY
                            landedOnPile = wp
                            break
                        }
                    }
                }
                if landedOnPile != nil {
                    tr.falling = false
                    tr.vx = 0; tr.vy = 0; tr.rotVel = 0
                    tr.node.run(.rotate(toAngle: 0, duration: 0.22))
                    for _ in 0..<8 {
                        spawnClump(at: CGPoint(x: p.x + rnd(-16, 16), y: p.y + 6),
                                   vel: CGVector(dx: rnd(-90, 90), dy: rnd(50, 140)),
                                   sourceID: -3, discardOnLanding: true)
                    }
                } else if p.y <= 2 {
                    p.y = 2
                    tr.falling = false
                    tr.onDock = false
                    tr.windowPile = nil
                    tr.baseScale = 1.62
                    tr.targetScale = min(tr.baseScale * 1.50, tr.baseScale * (1.0 + CGFloat(tr.giftsHung.count) * 0.09))
                    tr.vx = 0; tr.vy = 0; tr.rotVel = 0
                    tr.targetX = max(36, min(size.width - 36, p.x))
                    tr.targetY = 2
                    tr.anchorFrac = tr.targetX / max(1, size.width)
                    tr.node.run(.rotate(toAngle: 0, duration: 0.22))
                    for _ in 0..<8 {
                        spawnClump(at: CGPoint(x: p.x + rnd(-16, 16), y: 8),
                                   vel: CGVector(dx: rnd(-90, 90), dy: rnd(50, 140)),
                                   sourceID: -3, discardOnLanding: true)
                    }
                }
                tr.node.position = p
            } else {
                if let wp = tr.windowPile {
                    if piles.values.contains(where: { $0 === wp }),
                       tr.windowOffsetX >= 12 && tr.windowOffsetX <= wp.width - 12 {
                        tr.targetX = wp.minX + tr.windowOffsetX
                        tr.targetY = wp.topY - 1
                        tr.node.isHidden = wp.col(at: tr.targetX).map { wp.occ[$0] } ?? false
                    } else {
                        tr.windowPile = nil
                        tr.node.isHidden = false
                        tr.falling = true
                        tr.vx = rnd(-30, 30); tr.vy = 25; tr.rotVel = rnd(-1.2, 1.2)
                    }
                }
                var p = tr.node.position
                p.x += (tr.targetX - p.x) * posBlend
                p.y += (tr.targetY - p.y) * posBlend
                tr.node.position = p
            }
            if abs(tr.currentScale - tr.targetScale) > 0.002 {
                tr.currentScale += (tr.targetScale - tr.currentScale) * scaleBlend
                tr.node.setScale(tr.currentScale)
            }
        }
    }

    /// 程序化生成高对比度碎钻爆闪贴图（纯白锐利十字针芒 + 冰蓝棱镜外晕，亮色壁纸上也一眼可见爆闪）
    static let diamondGlintTex: SKTexture = {
        let sz = 96
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: sz, pixelsHigh: sz,
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let c = CGFloat(sz) * 0.5
        for py in 0..<sz {
            for px in 0..<sz {
                let u = (CGFloat(px) + 0.5 - c) / c
                let v = (CGFloat(py) + 0.5 - c) / c
                let d = hypot(u, v)
                if d >= 1.0 {
                    rep.setColor(.clear, atX: px, y: py)
                    continue
                }
                let core = exp(-d * d * 42.0)
                let crossH = exp(-abs(v) * 36.0) * exp(-abs(u) * 3.2)
                let crossV = exp(-abs(u) * 36.0) * exp(-abs(v) * 3.2)
                let d1 = (u + v) * 0.7071
                let d2 = (u - v) * 0.7071
                let diag = (exp(-abs(d1) * 44.0) * exp(-abs(d2) * 6.5) + exp(-abs(d2) * 44.0) * exp(-abs(d1) * 6.5)) * 0.45
                let star = min(1.0, core + (crossH + crossV) * 0.98 + diag)
                // 极细冰蓝棱镜微边（绝不糊成大块方片糖，保持 0.01 克拉碎钻纤细感）
                let halo = exp(-d * d * 18.0) * 0.34
                let a = min(1.0, max(star, halo))
                let whiteMix = min(1.0, star * 1.2)
                let r = 0.22 + 0.78 * whiteMix
                let g = 0.56 + 0.44 * whiteMix
                let b = 0.98 + 0.02 * whiteMix
                rep.setColor(NSColor(calibratedRed: r, green: g, blue: b, alpha: a), atX: px, y: py)
            }
        }
        let img = NSImage(size: NSSize(width: sz, height: sz))
        img.addRepresentation(rep)
        return SKTexture(image: img)
    }()

    // 加载精绘节日素材（星尘魔法圣诞树 / 糖果礼炮车 / 双鹿雪橇 16 帧 / 5 款马卡龙礼盒）
    private static var festiveTexCache: [String: SKTexture] = [:]
    private static var santaFramesCache: [SKTexture]?

    private static func resolveCustomFestiveURL(_ relPath: String) -> URL? {
        let fm = FileManager.default
        var roots: [URL] = []
        if let res = Bundle.main.resourceURL { roots.append(res.appendingPathComponent("CustomFestive")) }
        if let exeDir = Bundle.main.executableURL?.deletingLastPathComponent() { roots.append(exeDir.appendingPathComponent("assets/custom_festive")) }
        roots.append(URL(fileURLWithPath: "/Users/mian/Desktop/家里送来的/SnowTale/assets/custom_festive"))
        for r in roots {
            let u = r.appendingPathComponent(relPath)
            if fm.fileExists(atPath: u.path) { return u }
        }
        return nil
    }

    static func loadFestiveTexture(_ relPath: String) -> SKTexture? {
        if let cached = festiveTexCache[relPath] { return cached }
        guard let url = resolveCustomFestiveURL(relPath), let img = NSImage(contentsOf: url) else { return nil }
        let tex = SKTexture(image: img)
        tex.filteringMode = .linear
        festiveTexCache[relPath] = tex
        return tex
    }

    private static func loadSantaGallopFrames() -> [SKTexture] {
        if let cached = santaFramesCache { return cached }
        var frames: [SKTexture] = []
        for i in 0..<16 {
            if let t = loadFestiveTexture(String(format: "santa_sleigh/%02d.png", i)) {
                frames.append(t)
            }
        }
        santaFramesCache = frames
        return frames
    }

    /// 优先使用新版「星尘魔法圣诞树」高清原画 + 树梢错峰闪烁极细碎钻星芒
    func makeChristmasTree(scale: CGFloat, phase: Double) -> SKNode {
        if let treeTex = Self.loadFestiveTexture("tree.png") {
            let root = SKNode()
            root.setScale(scale)
            let targetH: CGFloat = 104
            let ratio = treeTex.size().width / max(1, treeTex.size().height)
            let sp = SKSpriteNode(texture: treeTex, size: CGSize(width: targetH * ratio, height: targetH))
            sp.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            sp.position = CGPoint(x: 0, y: -2)
            sp.zPosition = 1.0
            root.addChild(sp)

            // 叠加 24 颗错峰闪烁极细针芒碎钻，呼应原画上的流金星尘
            let glintTex = Self.diamondGlintTex
            var seed: UInt64 = UInt64(abs(phase * 1000)) + 2026
            func nextRand() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat((seed >> 33) & 0xFFFF) / 65535.0
            }
            for i in 0..<24 {
                let u = 0.14 + (CGFloat(i) / 24.0) * 0.78
                let y = 14.0 + u * 78.0
                let maxR = max(3.0, (1.0 - u) * 32.0)
                let x = (nextRand() * 2.0 - 1.0) * maxR
                let glint = SKSpriteNode(texture: glintTex)
                let sz = 8.0 + nextRand() * 6.0
                glint.size = CGSize(width: sz, height: sz)
                glint.position = CGPoint(x: x, y: y)
                glint.zPosition = 2.5
                glint.setScale(0.35)
                glint.alpha = 0.25
                root.addChild(glint)
                let rest = 0.55 + Double(nextRand()) * 1.15
                let flash = SKAction.repeatForever(.sequence([
                    .wait(forDuration: rest),
                    .group([.scale(to: 1.22, duration: 0.14), .fadeAlpha(to: 1.0, duration: 0.12), .rotate(byAngle: 0.28, duration: 0.14)]),
                    .group([.scale(to: 0.35, duration: 0.26), .fadeAlpha(to: 0.25, duration: 0.26), .rotate(byAngle: -0.28, duration: 0.26)])
                ]))
                glint.run(.sequence([.wait(forDuration: Double(nextRand()) * 1.5), flash]))
            }
            return root
        }
        let root = makeClassicPineTree(scale: scale, phase: phase)
        let glintTex = Self.diamondGlintTex
        let sparkleColors: [NSColor] = [
            NSColor(calibratedWhite: 1.0, alpha: 1.0),
            NSColor(calibratedRed: 0.88, green: 0.96, blue: 1.0, alpha: 1.0),
            NSColor(calibratedRed: 1.0, green: 0.94, blue: 0.74, alpha: 1.0),
        ]
        var seed: UInt64 = UInt64(abs(phase * 1000)) + 2026
        func nextRand() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat((seed >> 33) & 0xFFFF) / 65535.0
        }

        // 在深绿松枝上镶嵌 36 颗清晰透亮的十字针芒碎钻（常亮晶核 + 高频错峰绽放星芒，一眼可见 bling-bling！）
        for i in 0..<36 {
            let u = 0.06 + (CGFloat(i) / 36.0) * 0.86
            let y = 14.0 + u * 66.0
            let maxR = max(2.8, (1.0 - u) * 27.5)
            let x = (nextRand() * 2.0 - 1.0) * maxR
            let col = sparkleColors[i % sparkleColors.count]

            let holder = SKNode()
            holder.position = CGPoint(x: x, y: y)
            holder.zPosition = 2.65
            root.addChild(holder)

            // 1. 实心微钻晶核（.alpha 模式，保证在任何深浅背景上都能清晰看到一颗颗小钻）
            let gem = SKShapeNode(circleOfRadius: 1.0 + nextRand() * 0.6)
            gem.fillColor = col
            gem.strokeColor = .clear
            gem.alpha = 0.85
            holder.addChild(gem)

            // 2. 清晰十字针芒星晕（错峰高频“叮、叮”绽开）
            let glint = SKSpriteNode(texture: glintTex)
            let sz = 14.0 + nextRand() * 9.0
            glint.size = CGSize(width: sz, height: sz)
            glint.color = col
            glint.colorBlendFactor = 1.0
            glint.blendMode = .alpha
            glint.setScale(0.45)
            glint.alpha = 0.45
            holder.addChild(glint)

            let restDur = 0.45 + Double(nextRand()) * 0.95
            let flash = SKAction.repeatForever(.sequence([
                .wait(forDuration: restDur),
                .group([
                    .scale(to: 1.32, duration: 0.16),
                    .fadeAlpha(to: 1.0, duration: 0.14),
                    .rotate(byAngle: 0.28, duration: 0.16)
                ]),
                .group([
                    .scale(to: 0.45, duration: 0.30),
                    .fadeAlpha(to: 0.42, duration: 0.30),
                    .rotate(byAngle: -0.28, duration: 0.30)
                ])
            ]))
            glint.run(.sequence([.wait(forDuration: Double(nextRand()) * 1.4), flash]))
        }

        return root
    }

    // 上一版：精致暖光松树（4 层羽状松枝 + 窗口同款水滴彩灯 + 十字星芒树顶星）
    func makeClassicPineTree(scale: CGFloat, phase: Double) -> SKNode {
        let root = SKNode()
        root.setScale(scale)

        func addShape(_ s: SKShapeNode, fill: NSColor, stroke: NSColor = .clear, lw: CGFloat = 0, z: CGFloat = 0) {
            s.fillColor = fill
            s.strokeColor = stroke
            s.lineWidth = lw
            s.zPosition = z
            root.addChild(s)
        }

        // 1. 底部软雪垫 + 带木纹树干 + 蝴蝶结礼盒
        let snowBase = SKShapeNode(ellipseOf: CGSize(width: 48, height: 9))
        snowBase.position = CGPoint(x: 0, y: 0.5)
        addShape(snowBase, fill: NSColor(calibratedRed: 0.94, green: 0.97, blue: 1.0, alpha: 0.92), z: 0.1)

        let trunk = SKShapeNode(rectOf: CGSize(width: 11, height: 15), cornerRadius: 2.2)
        trunk.position = CGPoint(x: 0, y: 7.5)
        addShape(trunk, fill: NSColor(calibratedRed: 0.42, green: 0.24, blue: 0.13, alpha: 1), z: 0.2)

        let bark = SKShapeNode(rectOf: CGSize(width: 2.2, height: 10), cornerRadius: 1.0)
        bark.position = CGPoint(x: -1.5, y: 7)
        addShape(bark, fill: NSColor(calibratedRed: 0.56, green: 0.34, blue: 0.20, alpha: 0.85), z: 0.25)

        let giftColors: [(CGFloat, CGFloat, CGFloat, NSColor, NSColor)] = [
            (-16, 6.2, 11.5, NSColor(calibratedRed: 0.86, green: 0.20, blue: 0.26, alpha: 1), NSColor(calibratedRed: 0.99, green: 0.84, blue: 0.34, alpha: 1)),
            (15, 5.4, 10.5, NSColor(calibratedRed: 0.18, green: 0.52, blue: 0.34, alpha: 1), NSColor(calibratedRed: 0.98, green: 0.36, blue: 0.42, alpha: 1)),
        ]
        for (gx, gy, gs, boxCol, ribCol) in giftColors {
            let bh = gs * 0.85
            let box = SKShapeNode(rectOf: CGSize(width: gs, height: bh), cornerRadius: 1.8)
            box.position = CGPoint(x: gx, y: gy)
            addShape(box, fill: boxCol, z: 2.2)
            let ribV = SKShapeNode(rectOf: CGSize(width: 2.0, height: bh))
            ribV.position = CGPoint(x: gx, y: gy)
            addShape(ribV, fill: ribCol, z: 2.3)
            let ribH = SKShapeNode(rectOf: CGSize(width: gs, height: 1.9))
            ribH.position = CGPoint(x: gx, y: gy)
            addShape(ribH, fill: ribCol, z: 2.3)
            for bowDx in [-1.8, 1.8] as [CGFloat] {
                let bow = SKShapeNode(ellipseOf: CGSize(width: 3.6, height: 2.5))
                bow.position = CGPoint(x: gx + bowDx, y: gy + bh * 0.5 + 1.1)
                addShape(bow, fill: ribCol, z: 2.35)
            }
        }

        // 2. 四层羽状立体松树冠（深冬青绿底 + 偏光亮面侧叶 + 枝梢弧形细雪檐）
        let layers: [(by: CGFloat, ty: CGFloat, hw: CGFloat, dark: NSColor, mid: NSColor)] = [
            (12, 39, 31, NSColor(calibratedRed: 0.06, green: 0.28, blue: 0.17, alpha: 1), NSColor(calibratedRed: 0.09, green: 0.40, blue: 0.24, alpha: 1)),
            (27, 54, 25, NSColor(calibratedRed: 0.08, green: 0.34, blue: 0.20, alpha: 1), NSColor(calibratedRed: 0.12, green: 0.48, blue: 0.28, alpha: 1)),
            (43, 69, 19, NSColor(calibratedRed: 0.10, green: 0.40, blue: 0.24, alpha: 1), NSColor(calibratedRed: 0.15, green: 0.54, blue: 0.32, alpha: 1)),
            (59, 82, 12.5, NSColor(calibratedRed: 0.13, green: 0.46, blue: 0.27, alpha: 1), NSColor(calibratedRed: 0.19, green: 0.62, blue: 0.37, alpha: 1)),
        ]
        for (idx, l) in layers.enumerated() {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 0, y: l.ty))
            p.addCurve(to: CGPoint(x: l.hw, y: l.by + 1),
                       control1: CGPoint(x: l.hw * 0.52, y: (l.by + l.ty) * 0.5),
                       control2: CGPoint(x: l.hw * 0.82, y: l.by + 7))
            let scallops = 5
            for s in (0..<scallops).reversed() {
                let x1 = -l.hw + (2 * l.hw) * CGFloat(s) / CGFloat(scallops)
                let x2 = -l.hw + (2 * l.hw) * CGFloat(s + 1) / CGFloat(scallops)
                let mx = (x1 + x2) * 0.5
                p.addQuadCurve(to: CGPoint(x: x1, y: l.by + (s == 0 ? 1 : 2.5)),
                               control: CGPoint(x: mx, y: l.by - 2.6))
            }
            p.addCurve(to: CGPoint(x: 0, y: l.ty),
                       control1: CGPoint(x: -l.hw * 0.82, y: l.by + 7),
                       control2: CGPoint(x: -l.hw * 0.52, y: (l.by + l.ty) * 0.5))
            p.closeSubpath()
            let baseZ = CGFloat(idx) * 0.25 + 0.5
            addShape(SKShapeNode(path: p), fill: l.dark,
                     stroke: NSColor(calibratedRed: 0.04, green: 0.18, blue: 0.10, alpha: 0.55), lw: 0.8, z: baseZ)

            // 左侧偏光亮面松枝层次
            let hi = CGMutablePath()
            hi.move(to: CGPoint(x: 0, y: l.ty - 1))
            hi.addLine(to: CGPoint(x: -l.hw * 0.72, y: l.by + 2))
            hi.addCurve(to: CGPoint(x: 2, y: l.by + 3.5),
                        control1: CGPoint(x: -l.hw * 0.3, y: l.by - 0.8),
                        control2: CGPoint(x: -l.hw * 0.1, y: l.by + 2))
            hi.closeSubpath()
            addShape(SKShapeNode(path: hi), fill: l.mid, z: baseZ + 0.06)

            // 贴合枝梢的弧形细雪檐
            let snowPath = CGMutablePath()
            snowPath.move(to: CGPoint(x: -l.hw * 0.90, y: l.by + 2.0))
            snowPath.addCurve(to: CGPoint(x: -l.hw * 0.28, y: l.by + 4.0),
                              control1: CGPoint(x: -l.hw * 0.66, y: l.by + 0.6),
                              control2: CGPoint(x: -l.hw * 0.45, y: l.by + 5.2))
            snowPath.move(to: CGPoint(x: l.hw * 0.32, y: l.by + 3.8))
            snowPath.addCurve(to: CGPoint(x: l.hw * 0.88, y: l.by + 1.8),
                              control1: CGPoint(x: l.hw * 0.52, y: l.by + 5.0),
                              control2: CGPoint(x: l.hw * 0.72, y: l.by + 0.6))
            let se = SKShapeNode(path: snowPath)
            se.strokeColor = NSColor(white: 0.97, alpha: 0.86)
            se.lineWidth = 2.0
            se.lineCap = .round
            se.zPosition = baseZ + 0.14
            root.addChild(se)
        }

        // 3. 3道绕树彩灯串（1:1 复刻窗口同款：松针墨绿线 + 鎏金灯头 + 径向柔光晕 + 水滴玻璃灯泡 + 高光点）
        let garlands: [(p0: CGPoint, p1: CGPoint, ctrl: CGPoint, count: Int)] = [
            (CGPoint(x: -22, y: 20), CGPoint(x: 21, y: 29), CGPoint(x: 0, y: 14), 4),
            (CGPoint(x: -17, y: 37), CGPoint(x: 16, y: 45), CGPoint(x: 0, y: 31), 3),
            (CGPoint(x: -11, y: 54), CGPoint(x: 10, y: 61), CGPoint(x: 0, y: 49), 3),
        ]
        let palette = Self.garlandPalettes[max(0, min(Cfg.garlandPreset, Self.garlandPalettes.count - 1))]
        var bulbIdx = 0
        for g in garlands {
            let wirePath = CGMutablePath()
            wirePath.move(to: g.p0)
            wirePath.addQuadCurve(to: g.p1, control: g.ctrl)
            let wire = SKShapeNode(path: wirePath)
            wire.strokeColor = NSColor(calibratedRed: 0.09, green: 0.24, blue: 0.14, alpha: 0.92)
            wire.lineWidth = 1.25
            wire.lineCap = .round
            wire.zPosition = 2.0
            root.addChild(wire)

            for k in 0..<g.count {
                let u = (CGFloat(k) + 0.5) / CGFloat(g.count)
                let omt = 1 - u
                let bx = omt * omt * g.p0.x + 2 * omt * u * g.ctrl.x + u * u * g.p1.x
                let by = omt * omt * g.p0.y + 2 * omt * u * g.ctrl.y + u * u * g.p1.y
                let col = palette[bulbIdx % palette.count]

                let pivot = SKNode()
                pivot.position = CGPoint(x: bx, y: by)
                pivot.zPosition = 2.25
                root.addChild(pivot)

                let cap = SKShapeNode(rectOf: CGSize(width: 2.2, height: 1.9), cornerRadius: 0.6)
                cap.fillColor = NSColor(calibratedRed: 0.78, green: 0.66, blue: 0.34, alpha: 0.95)
                cap.strokeColor = .clear
                cap.position = CGPoint(x: 0, y: -1.2)
                cap.zPosition = 0.2
                pivot.addChild(cap)

                if let bt = bulbTex {
                    let glow = SKSpriteNode(texture: bt)
                    glow.size = CGSize(width: 17, height: 17)
                    glow.color = col
                    glow.colorBlendFactor = 1.0
                    glow.blendMode = .add
                    glow.alpha = 0.72
                    glow.position = CGPoint(x: 0, y: -4.2)
                    glow.zPosition = 0.4
                    pivot.addChild(glow)
                    let tw = SKAction.repeatForever(.sequence([
                        .fadeAlpha(to: 0.28, duration: 0.65 + Double(bulbIdx % 3) * 0.18),
                        .fadeAlpha(to: 0.94, duration: 0.65 + Double(bulbIdx % 3) * 0.18)
                    ]))
                    glow.run(.sequence([.wait(forDuration: phase + Double(bulbIdx) * 0.22), tw]))
                }

                let bulb = SKShapeNode(ellipseOf: CGSize(width: 3.8, height: 5.4))
                bulb.fillColor = col.blended(withFraction: 0.28, of: .white) ?? col
                bulb.strokeColor = col.withAlphaComponent(0.65)
                bulb.lineWidth = 0.45
                bulb.position = CGPoint(x: 0, y: -4.4)
                bulb.zPosition = 0.8
                pivot.addChild(bulb)

                let spec = SKShapeNode(circleOfRadius: 0.75)
                spec.fillColor = NSColor(white: 1.0, alpha: 0.88)
                spec.strokeColor = .clear
                spec.position = CGPoint(x: -0.6, y: -3.4)
                spec.zPosition = 1.0
                pivot.addChild(spec)

                bulbIdx += 1
            }
        }

        // 4. 亮面圣诞球 + 金属小挂钩 + 白色反光
        let ornaments: [(CGFloat, CGFloat, NSColor)] = [
            (-18, 28, NSColor(calibratedRed: 0.92, green: 0.22, blue: 0.28, alpha: 1)),
            (13, 33, NSColor(calibratedRed: 0.98, green: 0.78, blue: 0.28, alpha: 1)),
            (-7, 46, NSColor(calibratedRed: 0.38, green: 0.78, blue: 0.98, alpha: 1)),
        ]
        for (ox, oy, oc) in ornaments {
            let hook = SKShapeNode(rectOf: CGSize(width: 2.0, height: 1.5))
            hook.position = CGPoint(x: ox, y: oy + 3.2)
            addShape(hook, fill: NSColor(calibratedRed: 0.96, green: 0.84, blue: 0.44, alpha: 1), z: 2.15)
            let ball = SKShapeNode(circleOfRadius: 3.0)
            ball.position = CGPoint(x: ox, y: oy)
            addShape(ball, fill: oc, z: 2.18)
            let hi = SKShapeNode(circleOfRadius: 0.85)
            hi.position = CGPoint(x: ox - 0.9, y: oy + 1.0)
            addShape(hi, fill: NSColor(white: 1.0, alpha: 0.85), z: 2.2)
        }

        // 5. 树顶发光大五角星 + 柔光晕 + 细长十字星芒
        let starCenter = CGPoint(x: 0, y: 86)
        if let bt = bulbTex {
            let starGlow = SKSpriteNode(texture: bt)
            starGlow.size = CGSize(width: 34, height: 34)
            starGlow.color = NSColor(calibratedRed: 1.0, green: 0.86, blue: 0.35, alpha: 1)
            starGlow.colorBlendFactor = 1.0
            starGlow.blendMode = .add
            starGlow.alpha = 0.78
            starGlow.position = starCenter
            starGlow.zPosition = 2.4
            root.addChild(starGlow)
        }
        let crossPath = CGMutablePath()
        crossPath.move(to: CGPoint(x: starCenter.x - 13, y: starCenter.y))
        crossPath.addLine(to: CGPoint(x: starCenter.x + 13, y: starCenter.y))
        crossPath.move(to: CGPoint(x: starCenter.x, y: starCenter.y - 13))
        crossPath.addLine(to: CGPoint(x: starCenter.x, y: starCenter.y + 13))
        let cross = SKShapeNode(path: crossPath)
        cross.strokeColor = NSColor(calibratedRed: 1.0, green: 0.96, blue: 0.78, alpha: 0.72)
        cross.lineWidth = 0.9
        cross.zPosition = 2.45
        root.addChild(cross)

        let starPath = CGMutablePath()
        for i in 0..<10 {
            let angle = CGFloat(i) * .pi / 5.0 - .pi / 2.0
            let r: CGFloat = i.isMultiple(of: 2) ? 7.8 : 3.4
            let pt = CGPoint(x: starCenter.x + cos(angle) * r, y: starCenter.y - sin(angle) * r)
            if i == 0 { starPath.move(to: pt) } else { starPath.addLine(to: pt) }
        }
        starPath.closeSubpath()
        let star = SKShapeNode(path: starPath)
        star.fillColor = NSColor(calibratedRed: 1.0, green: 0.86, blue: 0.26, alpha: 1)
        star.strokeColor = NSColor(calibratedRed: 1.0, green: 0.96, blue: 0.72, alpha: 0.95)
        star.lineWidth = 0.8
        star.zPosition = 2.5
        root.addChild(star)
        let pulse = SKAction.repeatForever(.sequence([
            .scale(to: 1.14, duration: 0.9),
            .scale(to: 0.94, duration: 0.9)
        ]))
        star.run(.sequence([.wait(forDuration: phase), pulse]))

        return root
    }

    // MARK: Auto-clear snowplow

    /// Mean fill level (0...1) of the visible ground columns
    func groundFullness() -> CGFloat {
        guard let g = ground else { return 0 }
        var sum: CGFloat = 0
        var n = 0
        for c in 0..<g.count where !g.occ[c] && g.caps[c] > 1 {
            sum += g.h[c] / g.caps[c]
            n += 1
        }
        return n > 0 ? sum / CGFloat(n) : 0
    }

    func startCleanup(force: Bool = false) {
        guard !cleanupActive else { return }
        cleanupActive = true
        lastSweepT = t

        func setupGroundDockOcclusion() -> SKEffectNode? {
            groundOutsideDockCrop?.removeFromParent()
            groundOutsideDockCrop = nil
            groundInsideDockCrop?.removeFromParent()
            groundInsideDockCrop = nil
            guard let gr = dockGlassRect ?? dockRect, size.width > 40 else { return nil }

            // 保留 Dock 胶囊底边与屏幕最底部之间的物理缝隙（约 5 pt），缝隙内的小推车轮底依然清晰可见
            let pillBottomY = max(5.0, gr.minY)
            let pillRect = CGRect(x: gr.minX, y: pillBottomY, width: gr.width, height: max(12, gr.maxY - pillBottomY))
            let isLiquidGlassDock: Bool
            if #available(macOS 26.0, *) {
                isLiquidGlassDock = true
            } else {
                isLiquidGlassDock = false
            }
            let cornerR = isLiquidGlassDock ? min(19, pillRect.height * 0.26) : min(15, pillRect.height * 0.22)
            let stripH: CGFloat = max(140, gr.maxY + 40)
            let screenW = size.width

            let outsideMaskImg = NSImage(size: NSSize(width: screenW, height: stripH), flipped: false) { _ in
                guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
                let p = CGMutablePath()
                p.addRect(CGRect(x: 0, y: 0, width: screenW, height: stripH))
                p.addRoundedRect(in: pillRect, cornerWidth: cornerR, cornerHeight: cornerR)
                ctx.addPath(p)
                ctx.setFillColor(.white)
                ctx.fillPath(using: .evenOdd)
                return true
            }
            let outsideMask = SKSpriteNode(texture: SKTexture(image: outsideMaskImg))
            outsideMask.anchorPoint = .zero
            outsideMask.position = .zero
            let outCrop = SKCropNode()
            outCrop.maskNode = outsideMask
            outCrop.zPosition = 500
            world.addChild(outCrop)
            groundOutsideDockCrop = outCrop

            let insideMask = SKShapeNode(path: CGPath(roundedRect: pillRect, cornerWidth: cornerR, cornerHeight: cornerR, transform: nil))
            insideMask.fillColor = .white
            insideMask.strokeColor = .clear
            let inCrop = SKCropNode()
            inCrop.maskNode = insideMask
            inCrop.zPosition = 499
            let blur = SKEffectNode()
            blur.shouldEnableEffects = true
            blur.filter = CIFilter(name: "CIGaussianBlur", parameters: [kCIInputRadiusKey: isLiquidGlassDock ? 5.5 : 7.5])
            blur.alpha = isLiquidGlassDock ? 0.36 : 0.22
            inCrop.addChild(blur)
            world.addChild(inCrop)
            groundInsideDockCrop = inCrop
            return blur
        }

        let groundBlurLayer: SKEffectNode? = (ground != nil) ? setupGroundDockOcclusion() : nil

        func addSweeper(for surface: CleanupSurface, pile: Pile, scale: CGFloat, alwaysRun: Bool = false) {
            if !alwaysRun && !pile.h.contains(where: { $0 > 0.4 }) { return }
            let margin = 78 * scale
            let startX: CGFloat
            let endX: CGFloat
            if case .ground = surface {
                startX = pile.minX + pile.width + margin
                endX = pile.minX - margin
            } else if case .window(let wid) = surface {
                // 窗口铲雪车严格裁切到未被前台窗口遮挡的可见区段，绝不穿模开进前台窗口里！
                let bandMinY = pile.topY - 2
                let bandMaxY = pile.topY + 56 * scale
                var spans: [(CGFloat, CGFloat)] = [(pile.minX, pile.minX + pile.width)]
                for front in order {
                    if front.id == wid { break }
                    guard front.rect.maxY > bandMinY && front.rect.minY < bandMaxY else { continue }
                    let cutL = front.rect.minX - 24 * scale
                    let cutR = front.rect.maxX + 24 * scale
                    var next: [(CGFloat, CGFloat)] = []
                    for (a, b) in spans {
                        if cutR <= a || cutL >= b {
                            next.append((a, b))
                        } else {
                            if cutL > a { next.append((a, cutL)) }
                            if cutR < b { next.append((cutR, b)) }
                        }
                    }
                    spans = next
                    if spans.isEmpty { break }
                }
                guard let best = spans.max(by: { ($0.1 - $0.0) < ($1.1 - $1.0) }),
                      (best.1 - best.0) >= 72 else { return }
                startX = best.1 - 18 * scale
                endX = best.0 + 4 * scale
            } else {
                // Dock：直接从右侧表面实处驶出、铲尖抵达左缘即刻倾泻掉头坠落，绝不在表面外悬空行驶
                startX = pile.minX + max(20 * scale, pile.width - 18 * scale)
                endX = pile.minX + 4 * scale
            }
            let baseDuration = min(Cfg.sweepDuration, max(1.8, Cfg.sweepDuration * pile.width / max(1, size.width)))
            let baseSpeed = (endX - startX) / baseDuration
            let (s, wave) = makeSnowplow(style: Cfg.plowStyle)
            s.xScale = -scale
            s.yScale = scale
            s.position = CGPoint(x: startX, y: pile.topY)

            var frostedNode: SKNode? = nil
            var frostedWave: SKShapeNode? = nil
            if case .ground = surface, let outCrop = groundOutsideDockCrop, let blur = groundBlurLayer {
                outCrop.addChild(s)
                let (fs, fw) = makeSnowplow(style: Cfg.plowStyle)
                fs.xScale = -scale
                fs.yScale = scale
                fs.position = s.position
                blur.addChild(fs)
                frostedNode = fs
                frostedWave = fw
            } else {
                s.zPosition = 500
                s.alpha = 0
                world.addChild(s)
                s.run(.fadeIn(withDuration: 0.16))
                spawnBurstParticles(at: CGPoint(x: startX, y: pile.topY + 14), hearts: false)
            }
            let frontOffset = 42 * scale
            sweepers.append(ActiveSweeper(node: s, pushWave: wave, frostedNode: frostedNode, frostedWave: frostedWave,
                                          surface: surface,
                                          prevFrontX: startX - frontOffset, frontOffset: frontOffset,
                                          baseSpeed: baseSpeed, speed: baseSpeed * max(0.45, Cfg.plowSpeedScale), endX: endX))
        }

        if let g = ground { addSweeper(for: .ground, pile: g, scale: 1, alwaysRun: force) }
        if let d = dockPile { addSweeper(for: .dock, pile: d, scale: 0.78, alwaysRun: force) }
        for (id, p) in piles { addSweeper(for: .window(id), pile: p, scale: 0.65) }
        if sweepers.isEmpty {
            finishCleanup()
        } else {
            Stats.shared.addPlowTrip()
        }
    }

    /// 调配模式：切换涂装颜色时，若已有推车在运行则原地即时变色并闪星，否则立刻出动一辆所选配色推车
    func previewPlowStyle() {
        if cleanupActive && !sweepers.isEmpty {
            for idx in sweepers.indices {
                let old = sweepers[idx].node
                let (newNode, newWave) = makeSnowplow(style: Cfg.plowStyle)
                newNode.position = old.position
                newNode.xScale = old.xScale
                newNode.yScale = old.yScale
                newNode.zPosition = old.zPosition
                newWave.path = sweepers[idx].pushWave.path
                let parentNode = old.parent ?? world
                old.removeAllActions()
                old.removeFromParent()
                parentNode.addChild(newNode)
                sweepers[idx].node = newNode
                sweepers[idx].pushWave = newWave
                if let oldF = sweepers[idx].frostedNode {
                    let fParent = oldF.parent ?? world
                    let (fn, fw) = makeSnowplow(style: Cfg.plowStyle)
                    fn.position = oldF.position
                    fn.xScale = oldF.xScale
                    fn.yScale = oldF.yScale
                    fw.path = sweepers[idx].pushWave.path
                    oldF.removeAllActions()
                    oldF.removeFromParent()
                    fParent.addChild(fn)
                    sweepers[idx].frostedNode = fn
                    sweepers[idx].frostedWave = fw
                }
                spawnBurstParticles(at: CGPoint(x: newNode.position.x, y: newNode.position.y + 18), hearts: true)
            }
        } else {
            startCleanup(force: true)
        }
    }

    /// 调配模式：调节推车速度时，实时改变在途推车车速；若场上无车且调配开启则立即出车预览
    func updatePlowSpeedLive(spawnIfIdle: Bool) {
        let mul = max(0.45, Cfg.plowSpeedScale)
        if cleanupActive && !sweepers.isEmpty {
            for idx in sweepers.indices {
                sweepers[idx].speed = sweepers[idx].baseSpeed * mul
            }
        } else if spawnIfIdle && Cfg.plowLivePreview {
            startCleanup(force: true)
        }
    }

    func cleanupPile(for surface: CleanupSurface) -> Pile? {
        switch surface {
        case .ground: return ground
        case .dock: return dockPile
        case .window(let id): return piles[id]
        }
    }

    func burstCleanupColumns(in p: Pile, on surface: CleanupSurface,
                             from prevX: CGFloat, to front: CGFloat, budget: inout CGFloat) -> CGFloat {
        let sourceID: Int
        switch surface {
        case .ground: sourceID = -4
        case .dock: sourceID = SnowScene.dockID
        case .window(let id): sourceID = id
        }
        let loX = min(prevX, front), hiX = max(prevX, front)
        var collected: CGFloat = 0
        for c in 0..<p.count {
            let x = p.colX(c)
            guard x >= loX, x < hiX, !p.occ[c], p.h[c] > 0.4 else { continue }
            let hh = p.h[c]
            collected += hh
            p.h[c] = 0
            p.dirty = true
            var amount = hh / 4.5
            while amount > 0, budget > 0 {
                if amount < 1 && CGFloat.random(in: 0...1) > amount { break }
                spawnClump(at: CGPoint(x: x + rnd(-2, 2), y: p.topY + rnd(0, min(14, hh))),
                           vel: CGVector(dx: rnd(-320, -140), dy: rnd(90, 220)),
                           sourceID: sourceID, canSettle: false, discardOnLanding: true)
                amount -= 1
                budget -= 1
            }
        }
        return collected
    }

    func poofBalls(from prevX: CGFloat, to front: CGFloat, on surface: Pile) {
        let loX = min(prevX, front), hiX = max(prevX, front)
        var victims: Set<ObjectIdentifier> = []
        for b in balls where !b.dragging && !b.falling && b.pile === surface && b.x >= loX && b.x <= hiX {
            for part in stack(from: b) { victims.insert(ObjectIdentifier(part)) }
        }
        guard !victims.isEmpty else { return }
        var i = balls.count - 1
        while i >= 0 {
            let b = balls[i]
            if victims.contains(ObjectIdentifier(b)) {
                b.vel = CGVector(dx: rnd(-340, -180), dy: rnd(80, 200))
                b.decor?.removeFromParent(); b.decor = nil
                poof(b)
                b.node.removeFromParent()
                balls.remove(at: i)
            }
            i -= 1
        }
    }

    func finishCleanup() {
        cleanupActive = false
        cleanupGraceUntil = t + 1.2
        for p in piles.values { p.clear(); p.redraw() }
        dockPile?.clear()
        dockPile?.redraw()
        ground?.clear()
        ground?.redraw()
        for sweeper in sweepers {
            sweeper.node.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
            sweeper.frostedNode?.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
        }
        sweepers.removeAll()
        if let outC = groundOutsideDockCrop {
            groundOutsideDockCrop = nil
            outC.run(.sequence([.wait(forDuration: 0.35), .removeFromParent()]))
        }
        if let inC = groundInsideDockCrop {
            groundInsideDockCrop = nil
            inC.run(.sequence([.wait(forDuration: 0.35), .removeFromParent()]))
        }
    }

    /// Yellow snowplow trucks drive across every snowy surface, pushing a growing snow wave
    /// ahead of the blade and clearing piles and snowballs in their path.
    func stepCleanup(_ dt: CGFloat) {
        guard !sweepers.isEmpty else { finishCleanup(); return }
        var budget = CGFloat(max(0, Cfg.maxClumps - flakes.count + Cfg.effectiveTargetFlakes))
        var finished: [Int] = []
        for i in sweepers.indices {
            guard let p = cleanupPile(for: sweepers[i].surface) else {
                sweepers[i].node.run(.sequence([.fadeOut(withDuration: 0.2), .removeFromParent()]))
                finished.append(i)
                continue
            }
            let step = sweepers[i].speed * dt
            sweepers[i].node.position.x += step
            sweepers[i].frostedNode?.position = sweepers[i].node.position
            // 实时检测窗口铲雪车是否被更靠前窗口遮挡（防拖窗时穿模）
            if case .window(let wid) = sweepers[i].surface {
                let sc = max(0.3, abs(sweepers[i].node.xScale))
                let plowRect = CGRect(x: sweepers[i].node.position.x - 24 * sc, y: p.topY, width: 48 * sc, height: 50 * sc)
                var hiddenByFront = false
                for front in order {
                    if front.id == wid { break }
                    if front.rect.intersects(plowRect) { hiddenByFront = true; break }
                }
                sweepers[i].node.isHidden = hiddenByFront
            }
            let front = sweepers[i].node.position.x - sweepers[i].frontOffset
            let gathered = burstCleanupColumns(in: p, on: sweepers[i].surface,
                                               from: sweepers[i].prevFrontX, to: front, budget: &budget)
            poofBalls(from: sweepers[i].prevFrontX, to: front, on: p)
            sweepers[i].prevFrontX = front

            // Update snow ridge pushed in front of the plow blade (clamped to window/Dock edge so pushed snow cascades down instead of floating in mid-air)
            var waveM = max(0, min(32, sweepers[i].waveMass * (1 - dt * 1.4) + gathered * 0.28))
            var w = 18 + waveM * 1.5
            let h = 5 + waveM * 0.72
            if case .ground = sweepers[i].surface {
                // ground spans full screen width
            } else {
                let sc = max(0.2, abs(sweepers[i].node.xScale))
                let maxLocalX = (sweepers[i].node.position.x - p.minX) / sc
                if maxLocalX < 37 + w {
                    let shed = min(waveM, max(4.0, waveM * 9.0) * dt)
                    waveM = max(0, waveM - shed)
                    let dropCount = min(6, max(1, Int(ceil(shed * 0.9))))
                    for _ in 0..<dropCount where budget > 0 {
                        spawnClump(at: CGPoint(x: p.minX - rnd(0, 6), y: p.topY + rnd(0, 8)),
                                   vel: CGVector(dx: rnd(-95, -22), dy: rnd(-35, 35)),
                                   sourceID: -3, canSettle: true, settleBelowY: p.topY)
                        budget -= 1
                    }
                    w = max(0, min(w, maxLocalX - 37))
                }
            }
            sweepers[i].waveMass = waveM
            if waveM > 0.6 && w >= 3 {
                let wp = CGMutablePath()
                wp.move(to: CGPoint(x: 37, y: 0))
                wp.addQuadCurve(to: CGPoint(x: 37 + w * 0.45, y: h), control: CGPoint(x: 37 + w * 0.15, y: h * 0.9))
                wp.addQuadCurve(to: CGPoint(x: 37 + w, y: 0), control: CGPoint(x: 37 + w * 0.78, y: h * 0.65))
                wp.closeSubpath()
                sweepers[i].pushWave.path = wp
                sweepers[i].frostedWave?.path = wp
            } else {
                sweepers[i].pushWave.path = nil
                sweepers[i].frostedWave?.path = nil
            }

            if sweepers[i].node.position.x <= sweepers[i].endX {
                let swNode = sweepers[i].node
                switch sweepers[i].surface {
                case .window(_), .dock:
                    // 铲雪车刚离开窗口或 Dock 左缘时：余雪瀑布倾泻 + 车头立刻下沉前倾翻落消散
                    swNode.removeAllActions()
                    sweepers[i].pushWave.path = nil
                    let dropPt = swNode.position
                    for _ in 0..<12 {
                        spawnClump(at: CGPoint(x: p.minX + rnd(-5, 4), y: p.topY + rnd(2, 12)),
                                   vel: CGVector(dx: rnd(-110, -25), dy: rnd(-20, 65)),
                                   sourceID: -3, canSettle: true, settleBelowY: p.topY)
                    }
                    spawnBurstParticles(at: CGPoint(x: dropPt.x - 10, y: dropPt.y + 12), hearts: false)
                    let sc = max(0.3, abs(swNode.xScale))
                    let arc = CGMutablePath()
                    arc.move(to: dropPt)
                    arc.addQuadCurve(to: CGPoint(x: dropPt.x - 54 * sc, y: max(-40, dropPt.y - 210)),
                                     control: CGPoint(x: dropPt.x - 24 * sc, y: dropPt.y - 2))
                    let follow = SKAction.follow(arc, asOffset: false, orientToPath: false, duration: 0.72)
                    follow.timingMode = .easeIn
                    let tumble = SKAction.rotate(byAngle: 0.96, duration: 0.72)
                    let shrink = SKAction.group([.scaleX(to: -sc * 0.55, duration: 0.72),
                                                 .scaleY(to: sc * 0.55, duration: 0.72)])
                    let fade = SKAction.sequence([.wait(forDuration: 0.32), .fadeOut(withDuration: 0.40)])
                    swNode.run(.sequence([.group([follow, tumble, shrink, fade]), .removeFromParent()]))
                case .ground:
                    swNode.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
                    sweepers[i].frostedNode?.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
                }
                finished.append(i)
            }
        }
        for i in finished.reversed() { sweepers.remove(at: i) }
        if sweepers.isEmpty { finishCleanup() }
    }

    /// Four cute festive snowplow styles facing +x (caller flips xScale = -scale to drive right-to-left).
    /// 0: 经典工程黄  1: 圣诞红快车  2: 姜饼糖果车  3: 冰晶雪橇铲
    func makeSnowplow(style: Int = 0) -> (SKNode, SKShapeNode) {
        let n = SKNode()
        if let plowTex = Self.loadFestiveTexture("plow_berry.png") {
            let targetH: CGFloat = 56
            let ratio = plowTex.size().width / max(1, plowTex.size().height)
            let sp = SKSpriteNode(texture: plowTex, size: CGSize(width: targetH * ratio, height: targetH))
            sp.anchorPoint = CGPoint(x: 0.5, y: 0.0)
            sp.position = CGPoint(x: 0, y: -1)
            sp.zPosition = 2.0
            n.addChild(sp)
            sp.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: 1.5, duration: 0.16),
                .moveBy(x: 0, y: -1.5, duration: 0.16)
            ])))
        }
        let wave = SKShapeNode()
        wave.fillColor = NSColor(calibratedWhite: 0.98, alpha: 0.94)
        wave.strokeColor = .clear
        wave.zPosition = 2.5
        n.addChild(wave)
        return (n, wave)
    }

    // MARK: Extra actions (Build Snowman, Shake It Off, Snow Burst)

    func buildRandomSnowman() {
        // 75% 概率优先在 Dock 顶部空位生成，25% 在屏幕底部空位生成（若 Dock 不可用则回落到地面）
        var targetPile: Pile? = nil
        var targetX: CGFloat = size.width * 0.5

        func pickOpenColumn(in p: Pile, minGap: CGFloat, margin: Int) -> Int? {
            guard p.count > margin * 2 else { return nil }
            var candidates: [Int] = []
            for c in margin..<(p.count - margin) where !p.occ[c] {
                let x = p.colX(c)
                if !balls.contains(where: { !$0.falling && abs($0.x - x) < minGap }) {
                    candidates.append(c)
                }
            }
            return candidates.randomElement()
        }

        let preferDock = (dockPile != nil) && (Double.random(in: 0...1) < 0.75)
        if preferDock, let d = dockPile, let pick = pickOpenColumn(in: d, minGap: 44, margin: 8) {
            targetPile = d
            targetX = d.colX(pick)
        }
        if targetPile == nil, let g = ground, let pick = pickOpenColumn(in: g, minGap: 55, margin: 14) {
            targetPile = g
            targetX = g.colX(pick)
        }
        if targetPile == nil, let d = dockPile, d.count > 20 {
            let pick = Int.random(in: 8..<(d.count - 8))
            targetPile = d
            targetX = d.colX(pick)
        }
        if targetPile == nil, let g = ground {
            targetPile = g
            targetX = rnd(80, max(90, size.width - 80))
        }
        guard let pile = targetPile else { return }

        let radii: [CGFloat] = pile === dockPile ? [17, 12.5, 9] : [22, 16, 11.5]
        var st: [Snowball] = []
        for (idx, r) in radii.enumerated() {
            let b = Snowball(body: ballTex!, specks: speckTex!)
            b.r = r
            b.x = targetX
            if idx == 0 {
                b.pile = pile
                b.y = pile.topY + r - 1.5
            } else {
                let under = st[idx - 1]
                b.below = under
                b.y = under.y + under.r + r * 0.82
            }
            b.node.zPosition = 6.5 + CGFloat(idx) * 0.3
            b.layout()
            b.node.setScale(0.2)
            b.node.run(.sequence([.wait(forDuration: Double(idx) * 0.08),
                                  .scale(to: 1.08, duration: 0.14),
                                  .scale(to: 1.0, duration: 0.08)]))
            world.addChild(b.node)
            balls.append(b)
            st.append(b)
        }
        makeSnowman(st)
        trimBalls()
    }

    func shakeItOff() {
        for (id, p) in piles {
            release(p, vel: CGVector(dx: rnd(-260, 260), dy: rnd(260, 440)), id: id)
            p.redraw()
        }
        if let d = dockPile {
            release(d, vel: CGVector(dx: rnd(-240, 240), dy: rnd(240, 400)), id: SnowScene.dockID)
            d.redraw()
        }
        if let g = ground {
            release(g, vel: CGVector(dx: rnd(-220, 220), dy: rnd(280, 460)), id: -4)
            g.redraw()
        }
        for b in balls where !b.falling && !b.dragging {
            removeDecor(stackOf: b)
            b.drop(vel: CGVector(dx: rnd(-220, 220), dy: rnd(200, 380)), keepStack: false, burst: true)
        }
    }

    func snowBurst() {
        let count = Cfg.saveBattery ? 110 : 220
        for _ in 0..<count {
            spawnFlake(y: size.height + rnd(4, 240), burst: true)
        }
    }

    func syncDriftDepth() {
        for p in piles.values { p.updateMaxH(Cfg.windowPileMax); p.redraw() }
        dockPile?.updateMaxH(Cfg.dockPileMax)
        dockPile?.redraw()
        ground?.updateMaxH(Cfg.groundPileMax)
        ground?.redraw()
    }

    func setSnowOnWindows(_ on: Bool) {
        Cfg.snowOnWindows = on
        if !on {
            for (id, p) in piles {
                release(p, vel: .zero, id: id)
                p.remove()
            }
            piles.removeAll()
            lastRect.removeAll()
            order.removeAll()
            computeOcclusion()
            ground?.redraw()
        }
    }

    func setSnowOnDock(_ on: Bool) {
        Cfg.snowOnDock = on
        if !on {
            if let p = dockPile {
                release(p, vel: .zero, id: SnowScene.dockID)
                p.remove()
                dockPile = nil
            }
            if !Cfg.christmasTreesEnabled && !Cfg.dockBuddyEnabled {
                dockRect = nil
            }
            dockIsEstimated = false
            computeOcclusion()
            ground?.redraw()
            onDockStatusChange?()
        } else {
            dockAcc = 1.0
        }
    }

    // MARK: Reindeer flyby

    func startReindeer(forceWithSanta: Bool? = nil) {
        let withSanta = forceWithSanta ?? Cfg.santaWithReindeer
        if forceWithSanta != nil {
            reindeer?.removeAllActions()
            reindeer?.removeFromParent()
            reindeer = nil
        } else {
            guard !cleanupActive, reindeer == nil else { return }
        }
        lastReindeerT = t
        let r = makeReindeer(withSanta: withSanta)
        let leftToRight = Bool.random()
        reindeerDir = leftToRight ? 1 : -1
        santaDropAcc = 0.22
        if withSanta {
            santaFlightCount += 1
            // 前五次登场掉礼概率较高，之后平滑递减并无限趋近于 50%
            let dropChance = 0.50 + 0.48 * pow(0.74, Double(santaFlightCount - 1))
            santaDropActiveThisFlight = Double.random(in: 0..<1) < dropChance
        } else {
            santaDropActiveThisFlight = false
        }
        let margin: CGFloat = withSanta ? 210 : 140
        r.position = CGPoint(x: leftToRight ? -margin : size.width + margin,
                             y: rnd(size.height * 0.78, size.height * 0.90))
        r.xScale = leftToRight ? 1 : -1
        r.zPosition = 600
        world.addChild(r)
        reindeer = r
        if withSanta {
            Jingle.shared.playSantaArrival()
        } else if Cfg.jingle {
            Jingle.shared.play()
        }

        let fly = SKAction.moveTo(x: leftToRight ? size.width + margin : -margin,
                                  duration: TimeInterval(Cfg.reindeerFlightDuration))
        fly.timingMode = .easeInEaseOut
        let wobble = SKAction.repeat(.sequence([.moveBy(x: 0, y: 6, duration: 0.75),
                                                .moveBy(x: 0, y: -6, duration: 0.75)]),
                                     count: max(1, Int(ceil(Cfg.reindeerFlightDuration / 1.5))))
        r.run(.sequence([.group([fly, wobble]), .run { [weak self, weak r] in
            guard let self = self, let r = r else { return }
            r.removeFromParent()
            if self.reindeer === r { self.reindeer = nil }
        }]))
    }

    func makeReindeer(withSanta: Bool) -> SKNode {
        let n = SKNode()
        let gallopFrames = Self.loadSantaGallopFrames()
        if let first = gallopFrames.first {
            let targetW: CGFloat = 300
            let ratio = first.size().height / max(1, first.size().width)
            let sp = SKSpriteNode(texture: first, size: CGSize(width: targetW, height: targetW * ratio))
            sp.zPosition = 2.0
            n.addChild(sp)
            if gallopFrames.count > 1 {
                sp.run(.repeatForever(.animate(with: gallopFrames, timePerFrame: 0.055, resize: false, restore: false)))
            }
        }
        return n
    }

    // MARK: 圣诞老人抛洒圣诞礼盒

    func makeChristmasGiftBox(style: Int) -> (SKNode, CGFloat) {
        let idx = abs(style) % 5
        if let giftTex = Self.loadFestiveTexture(String(format: "gifts/%02d.png", idx)) {
            let g = SKNode()
            let targetH: CGFloat = 26
            let ratio = giftTex.size().width / max(1, giftTex.size().height)
            let sp = SKSpriteNode(texture: giftTex, size: CGSize(width: targetH * ratio, height: targetH))
            sp.zPosition = 1.0
            g.addChild(sp)
            return (g, targetH * 0.5)
        }
        let g = SKNode()
        let sizes: [CGSize] = [
            CGSize(width: 18, height: 16),
            CGSize(width: 21, height: 15),
            CGSize(width: 16, height: 19),
            CGSize(width: 20, height: 18),
        ]
        let sz = sizes[style % sizes.count]

        // 4 种经典圣诞礼物盒配色
        let themes: [(box: NSColor, lid: NSColor, ribbon: NSColor, dot: NSColor)] = [
            // 圣诞红金盒
            (NSColor(red: 0.86, green: 0.14, blue: 0.18, alpha: 1),
             NSColor(red: 0.94, green: 0.22, blue: 0.24, alpha: 1),
             NSColor(red: 0.98, green: 0.80, blue: 0.24, alpha: 1),
             .white),
            // 冬青绿红盒
            (NSColor(red: 0.11, green: 0.50, blue: 0.28, alpha: 1),
             NSColor(red: 0.16, green: 0.58, blue: 0.34, alpha: 1),
             NSColor(red: 0.90, green: 0.18, blue: 0.22, alpha: 1),
             NSColor(red: 0.98, green: 0.86, blue: 0.40, alpha: 1)),
            // 暖星金红盒
            (NSColor(red: 0.96, green: 0.76, blue: 0.28, alpha: 1),
             NSColor(red: 1.00, green: 0.84, blue: 0.38, alpha: 1),
             NSColor(red: 0.84, green: 0.12, blue: 0.18, alpha: 1),
             .white),
            // 冰雪奶油糖果盒
            (NSColor(red: 0.96, green: 0.95, blue: 0.92, alpha: 1),
             NSColor(red: 0.90, green: 0.16, blue: 0.22, alpha: 1),
             NSColor(red: 0.14, green: 0.56, blue: 0.32, alpha: 1),
             NSColor(red: 0.90, green: 0.16, blue: 0.22, alpha: 1)),
        ]
        let th = themes[style % themes.count]

        func add(_ s: SKShapeNode, _ fill: NSColor, _ pos: CGPoint, z: CGFloat = 0) {
            s.fillColor = fill
            s.strokeColor = NSColor(white: 0, alpha: 0.16)
            s.lineWidth = 0.6
            s.position = pos
            s.zPosition = z
            g.addChild(s)
        }

        // 盒身 + 微突出的礼盒盖 + 波点装饰
        add(SKShapeNode(rectOf: sz, cornerRadius: 2.5), th.box, .zero, z: 0)
        let lid = SKShapeNode(rectOf: CGSize(width: sz.width + 2.4, height: 4.5), cornerRadius: 1.5)
        add(lid, th.lid, CGPoint(x: 0, y: sz.height * 0.5 - 1.8), z: 0.5)

        for dx in [-sz.width * 0.26, sz.width * 0.26] {
            let dot = SKShapeNode(circleOfRadius: 1.4)
            dot.fillColor = th.dot.withAlphaComponent(0.75)
            dot.strokeColor = .clear
            dot.position = CGPoint(x: dx, y: -sz.height * 0.14)
            dot.zPosition = 0.6
            g.addChild(dot)
        }

        // 十字丝带 + 立体蝴蝶结
        let vRib = SKShapeNode(rectOf: CGSize(width: 3.6, height: sz.height + 2.4))
        vRib.fillColor = th.ribbon; vRib.strokeColor = .clear; vRib.zPosition = 1
        g.addChild(vRib)
        let hRib = SKShapeNode(rectOf: CGSize(width: sz.width + 1.8, height: 3.2))
        hRib.fillColor = th.ribbon; hRib.strokeColor = .clear; hRib.position = CGPoint(x: 0, y: -1); hRib.zPosition = 1
        g.addChild(hRib)

        let topY = sz.height * 0.5 + 1.4
        for sx in [-1.0, 1.0] as [CGFloat] {
            let loop = SKShapeNode(ellipseOf: CGSize(width: 6.5, height: 4.2))
            loop.fillColor = th.ribbon
            loop.strokeColor = NSColor(white: 1, alpha: 0.35)
            loop.lineWidth = 0.5
            loop.position = CGPoint(x: sx * 3.5, y: topY + 1.2)
            loop.zRotation = sx * -0.35
            loop.zPosition = 1.4
            g.addChild(loop)
        }
        let knot = SKShapeNode(circleOfRadius: 2.0)
        knot.fillColor = th.ribbon; knot.strokeColor = .clear
        knot.position = CGPoint(x: 0, y: topY + 0.4); knot.zPosition = 1.6
        g.addChild(knot)

        return (g, sz.height * 0.5)
    }

    func stepSantaGifts(_ dt: CGFloat) {
        // 1) 当圣诞老人驾驯鹿经过屏幕时，按渐近概率撒下成批圣诞包装礼物
        if let r = reindeer, santaDropActiveThisFlight {
            let rx = r.position.x
            let ry = r.position.y
            if rx > 10 && rx < size.width - 10 {
                santaDropAcc += dt
                if santaDropAcc >= 0.28 {
                    santaDropAcc = 0
                    let batch = Int.random(in: 2...3)
                    for _ in 0..<batch {
                        guard droppedGifts.count < 72 else { break }
                        let style = Int.random(in: 0...3)
                        let (node, halfH) = makeChristmasGiftBox(style: style)
                        node.position = CGPoint(x: rx - reindeerDir * rnd(32, 58) + rnd(-12, 12),
                                                y: ry - rnd(4, 14))
                        node.zPosition = 7.2
                        world.addChild(node)
                        let gift = DroppedGift(
                            node: node,
                            vel: CGVector(dx: reindeerDir * rnd(-55, 75) + rnd(-45, 45),
                                          dy: rnd(20, 95)),
                            rotVel: rnd(-3.4, 3.4),
                            halfH: halfH,
                            waveID: santaFlightCount
                        )
                        droppedGifts.append(gift)
                    }
                    //  sleigh 金星抛洒小火花
                    spawnBurstParticles(at: CGPoint(x: rx - reindeerDir * 44, y: ry - 2), hearts: true)
                }
            }
        }

        // 2) 更新掉落/停放礼盒物理
        var i = droppedGifts.count - 1
        while i >= 0 {
            let g = droppedGifts[i]
            if !g.resting {
                let prevY = g.node.position.y
                g.vel.dy -= Cfg.gravity * 0.34 * dt
                g.vel.dx += Cfg.windBias * 28 * dt
                var np = CGPoint(x: g.node.position.x + g.vel.dx * dt,
                                 y: g.node.position.y + g.vel.dy * dt)
                g.node.zRotation += g.rotVel * dt

                if g.vel.dy < 0, let surf = landingSurface(x: np.x, from: prevY - g.halfH + 1, to: np.y - g.halfH) {
                    let sy = (surf.col(at: np.x).map { surf.surface($0) } ?? surf.topY) + g.halfH - 1
                    np.y = max(np.y, sy)
                    if !g.bounced && abs(g.vel.dy) > 95 {
                        g.bounced = true
                        g.vel.dy = abs(g.vel.dy) * 0.28
                        g.vel.dx *= 0.45
                        g.rotVel *= 0.25
                    } else {
                        g.resting = true
                        g.restingPile = surf
                        g.vel = .zero
                        g.rotVel = 0
                        g.node.run(.rotate(toAngle: 0, duration: 0.14))
                        for _ in 0..<4 {
                            spawnClump(at: CGPoint(x: np.x + rnd(-6, 6), y: sy),
                                       vel: CGVector(dx: rnd(-50, 50), dy: rnd(30, 80)),
                                       sourceID: -3, discardOnLanding: true)
                        }
                    }
                }
                g.node.position = np
                if np.y < -45 || np.x < -60 || np.x > size.width + 60 {
                    g.node.removeFromParent()
                    droppedGifts.remove(at: i)
                }
            } else {
                if let rp = g.restingPile {
                    let valid = (rp === ground) || (rp === dockPile) || piles.values.contains(where: { $0 === rp })
                    if valid, let c = rp.col(at: g.node.position.x) {
                        g.node.isHidden = rp.occ[c]
                    } else {
                        g.resting = false
                        g.bounced = false
                        g.restingPile = nil
                        g.node.isHidden = false
                        g.vel = CGVector(dx: rnd(-25, 25), dy: 10)
                    }
                }
                g.restAge += dt
                if g.restAge > 36.0 && !g.fadeStarted {
                    g.fadeStarted = true
                    g.node.run(.sequence([.fadeOut(withDuration: 0.8), .removeFromParent()]))
                    droppedGifts.remove(at: i)
                }
            }
            i -= 1
        }
    }
}
