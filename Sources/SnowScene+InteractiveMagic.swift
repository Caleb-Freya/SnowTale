import Cocoa
import SpriteKit

// MARK: - 烟花、照片许愿树、暖心盲盒流星雨、随时间变天色与深夜打盹

extension SnowScene {
    // MARK: 星钻圣诞树同款高频碎钻细闪层（不改原版雪花形态，额外叠满屏高频尖峰“叮叮叮”碎钻火彩）
    func stepDiamondSnowGlints(_ dt: CGFloat) {
        guard snowfallEnabled, !hasFullscreenApp, Cfg.weatherMode == .snow else {
            for item in interactive.diamondDust { item.node.isHidden = true }
            return
        }
        // 1. 初始化 65 颗飘落中的高频碎钻星芒粒子（复刻 pow(sin, 12) 清脆尖峰爆闪）
        let targetCount = Cfg.saveBattery ? 26 : 65
        if interactive.diamondDust.count < targetCount && size.width > 100 {
            let tints: [NSColor] = [
                NSColor(calibratedWhite: 1.0, alpha: 1),
                NSColor(calibratedRed: 0.86, green: 0.95, blue: 1.0, alpha: 1),
                NSColor(calibratedRed: 1.0, green: 0.95, blue: 0.78, alpha: 1),
            ]
            while interactive.diamondDust.count < targetCount {
                let sp = SKSpriteNode(texture: SnowScene.diamondGlintTex)
                let baseSz = rnd(6.5, 11.5)
                sp.size = CGSize(width: baseSz, height: baseSz)
                sp.color = tints[interactive.diamondDust.count % tints.count]
                sp.colorBlendFactor = 0.4
                sp.blendMode = .alpha
                sp.position = CGPoint(x: rnd(0, size.width), y: rnd(0, size.height))
                sp.zPosition = 9.2
                world.addChild(sp)
                interactive.diamondDust.append((
                    node: sp,
                    vx: rnd(-14, 14),
                    vy: -rnd(26, 68),
                    phase: rnd(0, 6.28),
                    freq: rnd(3.2, 6.4),
                    baseSize: baseSz
                ))
            }
        }
        for i in interactive.diamondDust.indices {
            let item = interactive.diamondDust[i]
            item.node.isHidden = false
            var p = item.node.position
            p.x += (item.vx + Cfg.windBias * 90 + sin(t * 1.4 + item.phase) * 14) * dt
            p.y += item.vy * Cfg.fallSpeed * 0.72 * dt
            if p.y < -20 { p.y = size.height + rnd(10, 40); p.x = rnd(0, size.width) }
            if p.x < -20 { p.x += size.width + 40 } else if p.x > size.width + 20 { p.x -= size.width + 40 }
            item.node.position = p

            // 极细碎钻尖峰闪耀：精致小巧、清脆细闪，绝不笨重
            let s = max(0, sin(t * item.freq + item.phase))
            let peak = pow(s, 7.0)
            let sc = 0.30 + 0.95 * peak
            item.node.setScale(sc)
            item.node.alpha = 0.22 + 0.78 * peak
            item.node.zRotation += dt * (0.4 + 2.0 * peak)
        }

        // 2. 在正在下落的“原版六角雪花”切面上高频触发极细精致冰钻细闪
        interactive.flakeGlintAcc += dt
        let interval: CGFloat = Cfg.saveBattery ? 0.14 : 0.045
        if interactive.flakeGlintAcc >= interval {
            interactive.flakeGlintAcc = 0
            let candidates = flakes.filter { !$0.isClump && $0.sparkle && $0.node.position.y > 40 && $0.node.position.y < size.height - 20 }
            if let f = candidates.randomElement() {
                let flash = SKSpriteNode(texture: SnowScene.diamondGlintTex)
                let sz = min(16, max(10, f.baseVisualSize * 1.15))
                flash.size = CGSize(width: sz, height: sz)
                flash.colorBlendFactor = 0.0
                flash.position = f.node.position
                flash.zPosition = f.node.zPosition + 0.6
                flash.setScale(0.25)
                flash.alpha = 0.0
                world.addChild(flash)
                flash.run(.sequence([
                    .group([.scale(to: 1.18, duration: 0.10), .fadeAlpha(to: 1.0, duration: 0.08), .rotate(byAngle: 0.32, duration: 0.10)]),
                    .group([.scale(to: 0.20, duration: 0.20), .fadeAlpha(to: 0.0, duration: 0.20), .moveBy(x: 0, y: -10, duration: 0.20)]),
                    .removeFromParent()
                ]))
            }
        }
    }

    // MARK: 🎈 双人热气球缓缓降落（小兔子 🐰 + Claw 小螃蟹 🦀 同乘藤篮）
    func launchDuoHotAirBalloon() {
        guard !hasFullscreenApp, size.width > 120 else { return }
        let startX = rnd(size.width * 0.22, size.width * 0.78)
        let startY = size.height + 68
        let root = makeDuoHotAirBalloonNode()
        root.position = CGPoint(x: startX, y: startY)
        root.zPosition = 16
        world.addChild(root)
        interactive.balloons.append(InteractiveHub.HotAirBalloon(root: root, x: startX, y: startY, phase: rnd(0, 6.28)))
    }

    func stepHotAirBalloons(_ dt: CGFloat) {
        // 每 95 秒自动飘下一只双人热气球（也可在面板随时点按钮召唤）
        interactive.balloonAutoAcc += dt
        if interactive.balloonAutoAcc >= 95.0 {
            interactive.balloonAutoAcc = 0
            if interactive.balloons.isEmpty { launchDuoHotAirBalloon() }
        }
        guard !interactive.balloons.isEmpty else { return }
        let floorY = (dockRect?.maxY ?? 2) + 28
        for i in interactive.balloons.indices.reversed() {
            let b = interactive.balloons[i]
            guard !b.landed else { continue }
            b.y -= 42.0 * dt
            b.x += (sin(t * 1.1 + b.phase) * 26.0 + Cfg.windBias * 35.0) * dt
            b.x = max(65, min(size.width - 65, b.x))
            b.root.position = CGPoint(x: b.x, y: b.y)
            b.root.zRotation = 0 // 端端正正平稳飘落，不斜着歪掉正面小兔子

            // 偶尔从藤篮里飘出一颗小粉红爱心
            if Int.random(in: 0..<65) == 0 {
                spawnBurstParticles(at: CGPoint(x: b.x, y: b.y - 26), hearts: true)
            }

            if b.y <= floorY {
                b.landed = true
                let landPos = CGPoint(x: b.x, y: floorY)
                spawnBurstParticles(at: landPos, hearts: true)
                // 热气球温柔松绳飘走淡出（不弹落地气泡，画面更干净）
                b.root.run(.sequence([
                    .group([.moveBy(x: rnd(-35, 35), y: 180, duration: 2.2), .fadeOut(withDuration: 2.2)]),
                    .removeFromParent()
                ]))
                interactive.balloons.remove(at: i)
            }
        }
    }

    private func makeDuoHotAirBalloonNode() -> SKNode {
        let root = SKNode()

        // 优先使用新版精绘「圣诞礼物热气球」大气囊小篮筐前后两层切分图，实现 100% 真实篮筐遮挡关系！
        if let backTex = SnowScene.loadFestiveTexture("balloon_back.png"),
           let frontTex = SnowScene.loadFestiveTexture("balloon_front.png") {
            let totalH: CGFloat = 252
            let ratio = backTex.size().width / max(1, backTex.size().height)
            let totalW = totalH * ratio

            // 1. 轻盈大气囊 + 吊绳 + 篮筐后内壁（z=0.5）
            let backSp = SKSpriteNode(texture: backTex, size: CGSize(width: totalW, height: totalH))
            backSp.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            backSp.position = CGPoint(x: 0, y: 24)
            backSp.zPosition = 0.5
            root.addChild(backSp)

            // 2. 精巧篮筐夹层里：左·正面垂耳圣诞兔（自带开心弯弯笑眼表情切换！）+ 右·`> <` 表情 Claw 小螃蟹并排贴贴（均在 z=12 前篮壁后面，绝不穿模！）
            if let frontBunnyTex = SnowScene.loadFestiveTexture("bunny_front.png") {
                let bunnyH: CGFloat = 62
                let bRatio = frontBunnyTex.size().width / max(1, frontBunnyTex.size().height)
                let happyBunnyTex = SnowScene.loadFestiveTexture("bunny_front_happy.png")
                let bunnySp = SKSpriteNode(texture: happyBunnyTex ?? frontBunnyTex, size: CGSize(width: bunnyH * bRatio, height: bunnyH))
                bunnySp.anchorPoint = CGPoint(x: 0.5, y: 0.0)
                bunnySp.position = CGPoint(x: -16, y: -82)
                bunnySp.zPosition = 1.0
                if let happyTex = happyBunnyTex {
                    bunnySp.run(.repeatForever(.sequence([
                        .setTexture(happyTex),
                        .wait(forDuration: 2.0),
                        .setTexture(frontBunnyTex),
                        .wait(forDuration: 1.6)
                    ])))
                }
                root.addChild(bunnySp)
            }

            let (crabNode, _, _) = makeBuddyNode(kind: .crab)
            crabNode.setScale(0.84)
            crabNode.position = CGPoint(x: 17, y: -67)
            crabNode.zPosition = 1.0
            root.addChild(crabNode)

            // 3. 热气球篮筐前壁 + 两侧红蝴蝶结 + 金色三角彩旗（z=12.0，严丝合缝盖住两只下半身！）
            let frontSp = SKSpriteNode(texture: frontTex, size: CGSize(width: totalW, height: totalH))
            frontSp.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            frontSp.position = CGPoint(x: 0, y: 24)
            frontSp.zPosition = 12.0
            root.addChild(frontSp)

            return root
        }

        return root
    }

    // MARK: 零权限逐键响应打字弹雪（复刻顶边雪珠“啵啵”向上弹跳效果，窗口零抖动、无需辅助功能）
    func stepTypingSnowBounce(_ dt: CGFloat) {
        guard Cfg.typingShakeEnabled, !hasFullscreenApp else { return }
        let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
        let prevIdle = interactive.lastKeyIdleSeconds
        interactive.lastKeyIdleSeconds = idle
        // 只要检测到刚按下新键（idle 突然回落）且间隔 >= 0.045s，立刻在最顶层窗口顶边弹起晶莹小雪珠
        if idle < prevIdle - 0.005 || (idle < 0.045 && t - interactive.lastTypeBounceT > 0.075) {
            interactive.lastTypeBounceT = t
            spawnTypingSnowBeadsOnTopWindow()
        }
    }

    func spawnTypingSnowBeadsOnTopWindow() {
        guard let topWin = order.first, let pile = piles[topWin.id], pile.width > 90 else { return }
        let count = Int.random(in: 2...4)
        for _ in 0..<count {
            let x = pile.minX + rnd(20, pile.width - 20)
            let baseY = pile.topY + 1.5
            let radius = rnd(1.5, 3.1)
            let bead = SKShapeNode(circleOfRadius: radius)
            let tint = NSColor(calibratedRed: rnd(0.76, 0.94), green: rnd(0.86, 0.97), blue: 1.0, alpha: 0.92)
            bead.fillColor = tint
            bead.strokeColor = NSColor(white: 1.0, alpha: 0.75)
            bead.lineWidth = 0.4
            bead.position = CGPoint(x: x, y: baseY)
            bead.zPosition = 9.5
            world.addChild(bead)

            // 精致抛物线向上弹跳再落回雪线（像官端那样轻盈灵动）
            let jumpH = rnd(10, 24)
            let driftX = rnd(-14, 14)
            let up = SKAction.moveBy(x: driftX * 0.45, y: jumpH, duration: 0.16)
            up.timingMode = .easeOut
            let down = SKAction.moveBy(x: driftX * 0.55, y: -jumpH * 0.88, duration: 0.22)
            down.timingMode = .easeIn
            bead.run(.sequence([
                up,
                .group([down, .fadeOut(withDuration: 0.22), .scale(to: 0.45, duration: 0.22)]),
                .removeFromParent()
            ]))
        }
    }

    func addPhotoToTree(url: URL) {
        var paths = Cfg.treePhotoPaths
        if !paths.contains(url.path) {
            paths.append(url.path)
            if paths.count > 8 { paths.removeFirst() }
            Cfg.treePhotoPaths = paths
        }
        rebuildTreePhotoOrnaments()
        showSpeechBubble("照片挂上圣诞树啦！点小相框可放大 🖼️", at: CGPoint(x: size.width * 0.5, y: size.height - 82), duration: 2.8)
    }

    func rebuildTreePhotoOrnaments() {
        for item in interactive.photoOrnaments { item.node.removeFromParent() }
        interactive.photoOrnaments.removeAll()
        guard Cfg.photoWishTreeEnabled, !trees.isEmpty else { return }
        let paths = Cfg.treePhotoPaths.filter { FileManager.default.fileExists(atPath: $0) }
        guard !paths.isEmpty else { return }

        for (i, path) in paths.enumerated() {
            guard let img = NSImage(contentsOfFile: path) else { continue }
            let tr = trees[i % trees.count]
            let tex = SKTexture(image: img)
            let frame = SKNode()
            let border = SKShapeNode(rectOf: CGSize(width: 22, height: 26), cornerRadius: 2.5)
            border.fillColor = NSColor(calibratedRed: 0.99, green: 0.97, blue: 0.93, alpha: 0.96)
            border.strokeColor = NSColor(calibratedRed: 0.95, green: 0.78, blue: 0.42, alpha: 0.95)
            border.lineWidth = 1.2
            frame.addChild(border)

            let pic = SKSpriteNode(texture: tex, size: CGSize(width: 18, height: 18))
            pic.position = CGPoint(x: 0, y: 2)
            frame.addChild(pic)

            let row = i / max(1, trees.count)
            let ox: CGFloat = (row % 2 == 0 ? -1 : 1) * (12 + CGFloat(row % 3) * 6)
            let oy: CGFloat = 34 + CGFloat(row % 4) * 18
            frame.position = CGPoint(x: ox, y: oy)
            frame.zPosition = 8
            tr.node.addChild(frame)
            interactive.photoOrnaments.append(InteractiveHub.PhotoOrnament(node: frame, path: path, tree: tr))
        }
    }

    func tryOpenPhotoOrnament(at m: CGPoint) -> Bool {
        if let viewer = interactive.photoViewerNode {
            viewer.run(.sequence([.group([.scale(to: 0.85, duration: 0.15), .fadeOut(withDuration: 0.15)]), .removeFromParent()]))
            interactive.photoViewerNode = nil
            return true
        }
        guard Cfg.photoWishTreeEnabled else { return false }
        for item in interactive.photoOrnaments {
            guard let parent = item.node.parent else { continue }
            let wp = parent.convert(item.node.position, to: self)
            if hypot(m.x - wp.x, m.y - wp.y) < 18 {
                showPhotoPolaroidPreview(path: item.path)
                return true
            }
        }
        return false
    }

    private func showPhotoPolaroidPreview(path: String) {
        interactive.photoViewerNode?.removeFromParent()
        guard let img = NSImage(contentsOfFile: path) else { return }
        let tex = SKTexture(image: img)
        let card = SKNode()
        card.position = CGPoint(x: size.width * 0.5, y: size.height * 0.54)
        card.zPosition = 45

        let bg = SKShapeNode(rectOf: CGSize(width: 280, height: 320), cornerRadius: 10)
        bg.fillColor = NSColor(calibratedRed: 0.99, green: 0.97, blue: 0.94, alpha: 0.98)
        bg.strokeColor = NSColor(calibratedRed: 0.92, green: 0.78, blue: 0.52, alpha: 0.9)
        bg.lineWidth = 2.0
        card.addChild(bg)

        let aspect = max(0.4, min(2.2, img.size.width / max(1, img.size.height)))
        let maxW: CGFloat = 248, maxH: CGFloat = 230
        let drawW = aspect >= maxW / maxH ? maxW : maxH * aspect
        let drawH = aspect >= maxW / maxH ? maxW / aspect : maxH
        let pic = SKSpriteNode(texture: tex, size: CGSize(width: drawW, height: drawH))
        pic.position = CGPoint(x: 0, y: 24)
        card.addChild(pic)

        let note = Cfg.customWishNotes.randomElement() ?? "珍藏这一刻 ✨"
        let lbl = SKLabelNode(text: note)
        lbl.fontName = "PingFangSC-Medium"
        lbl.fontSize = 12
        lbl.fontColor = NSColor(calibratedRed: 0.24, green: 0.20, blue: 0.22, alpha: 1)
        lbl.position = CGPoint(x: 0, y: -124)
        card.addChild(lbl)

        let tip = SKLabelNode(text: "点一下卡片收回圣诞树")
        tip.fontName = "PingFangSC-Regular"
        tip.fontSize = 10
        tip.fontColor = NSColor(calibratedRed: 0.52, green: 0.46, blue: 0.44, alpha: 1)
        tip.position = CGPoint(x: 0, y: -144)
        card.addChild(tip)

        card.setScale(0.25)
        card.alpha = 0
        world.addChild(card)
        card.run(.group([.scale(to: 1.0, duration: 0.22), .fadeIn(withDuration: 0.18)]))
        interactive.photoViewerNode = card
    }

    func triggerWishBoxAndMeteorShower() {
        let note = Cfg.customWishNotes.randomElement() ?? "愿你天天开心 ✨"
        showSpeechBubble("🎁 \(note)", at: CGPoint(x: size.width * 0.5, y: size.height * 0.66), duration: 3.4)
        // 浪漫长尾银金流星雨：12 颗带修长渐隐光尾 + 十字星芒头部的流星斜划过屏幕上方
        let meteorTints: [NSColor] = [
            NSColor(calibratedRed: 1.0, green: 0.92, blue: 0.68, alpha: 1),
            NSColor(calibratedRed: 0.78, green: 0.93, blue: 1.0, alpha: 1),
            NSColor(calibratedRed: 1.0, green: 0.82, blue: 0.90, alpha: 1)
        ]
        for i in 0..<12 {
            let delay = Double(i) * 0.24 + Double.random(in: 0...0.12)
            run(.sequence([.wait(forDuration: delay), .run { [weak self] in
                guard let self = self else { return }
                let sx = rnd(self.size.width * 0.28, self.size.width * 1.02)
                let sy = rnd(self.size.height * 0.68, self.size.height * 0.98)
                let dx = -rnd(340, 560)
                let dy = -rnd(160, 270)
                let angle = atan2(dy, dx)
                let tailLen = rnd(95, 155)
                let col = meteorTints[i % meteorTints.count]

                let meteor = SKNode()
                meteor.position = CGPoint(x: sx, y: sy)
                meteor.zRotation = angle
                meteor.zPosition = 20.5

                // 外层柔光长尾 + 内层锐利纯白细尾
                let outerPath = CGMutablePath()
                outerPath.move(to: CGPoint(x: -tailLen, y: 0))
                outerPath.addLine(to: CGPoint(x: 0, y: 0))
                let outerTail = SKShapeNode(path: outerPath)
                outerTail.strokeColor = col.withAlphaComponent(0.55)
                outerTail.lineWidth = 3.2
                outerTail.lineCap = .round
                outerTail.glowWidth = 4.0
                meteor.addChild(outerTail)

                let innerPath = CGMutablePath()
                innerPath.move(to: CGPoint(x: -tailLen * 0.72, y: 0))
                innerPath.addLine(to: CGPoint(x: 0, y: 0))
                let innerTail = SKShapeNode(path: innerPath)
                innerTail.strokeColor = NSColor(white: 1.0, alpha: 0.95)
                innerTail.lineWidth = 1.4
                innerTail.lineCap = .round
                meteor.addChild(innerTail)

                // 头部锐利十字碎钻星芒
                let head = SKSpriteNode(texture: SnowScene.diamondGlintTex)
                let hsz = rnd(15, 22)
                head.size = CGSize(width: hsz, height: hsz)
                head.position = .zero
                meteor.addChild(head)

                self.world.addChild(meteor)
                let dur = Double(rnd(0.68, 0.96))
                let glide = SKAction.moveBy(x: dx, y: dy, duration: dur)
                glide.timingMode = .easeOut
                meteor.alpha = 0.0
                meteor.run(.sequence([
                    .group([
                        glide,
                        .sequence([
                            .fadeAlpha(to: 1.0, duration: 0.12),
                            .wait(forDuration: max(0.1, dur - 0.36)),
                            .fadeOut(withDuration: 0.24)
                        ])
                    ]),
                    .removeFromParent()
                ]))
            }]))
        }
    }

    func stepTimeOfDayAndSleep(_ dt: CGFloat) {
        interactive.timeCheckAcc += dt
        if interactive.timeCheckAcc >= 15.0 {
            interactive.timeCheckAcc = 0
            if Cfg.timeOfDaySkyEnabled {
                let hour = Calendar.current.component(.hour, from: Date())
                if hour >= 17 && hour < 19 {
                    nightSky.color = NSColor(calibratedRed: 0.28, green: 0.14, blue: 0.22, alpha: 0.24)
                    nightSky.colorBlendFactor = 0.35
                } else if hour >= 23 || hour < 6 {
                    nightSky.color = NSColor(calibratedRed: 0.06, green: 0.16, blue: 0.24, alpha: 0.32)
                    nightSky.colorBlendFactor = 0.40
                    if let sleepy = buddies.randomElement(), t - interactive.lastSleepBubbleT > 25 {
                        interactive.lastSleepBubbleT = t
                        showSpeechBubble("Zzz... 盖好小被子睡觉啦 🌙", at: CGPoint(x: sleepy.x, y: sleepy.y + 44), duration: 3.0)
                    }
                } else {
                    nightSky.colorBlendFactor = 0.0
                }
            }
        }
    }
}
