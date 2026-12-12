import Cocoa
import SpriteKit

// MARK: - 独立天气系统驱动（飘雪 / 细雨 + 自然轮换 + 小动物雨伞 + 积雪融化）

extension SnowScene {
    func setupWeatherSystem() {
        weather.ensureTextures()
        if weather.rainRoot.parent == nil {
            weather.rainRoot.zPosition = 7.2
            world.addChild(weather.rainRoot)
        }
        syncRainAmbience()
    }

    func setWeatherMode(_ mode: WeatherMode, showNotice: Bool = false) {
        guard Cfg.weatherMode != mode || showNotice else { return }
        Cfg.weatherMode = mode
        weather.autoCycleAcc = 0

        syncRainAmbience()
        syncBuddyUmbrellas()

        if showNotice && !hasFullscreenApp {
            let msg = (mode == .snow) ? "❄️ 飘雪模式开启" : "🌧️ 细雨模式开启，小动物撑伞啦"
            showSpeechBubble(msg, at: CGPoint(x: size.width * 0.5, y: size.height - 76), duration: 2.2)
        }
        onWeatherModeChange?()
    }

    func syncRainAmbience() {
        let active = snowfallEnabled && !isPaused && Cfg.weatherMode == .rain
        RainAmbience.shared.sync(active: active, intensity: Cfg.intensityFraction)
    }

    func stepWeatherSystem(_ dt: CGFloat) {
        // 1. 自然轮换模式（每 15 分钟悄悄在飘雪与细雨间切换）
        if Cfg.weatherAutoCycle && snowfallEnabled && !hasFullscreenApp {
            weather.autoCycleAcc += dt
            if weather.autoCycleAcc >= Cfg.weatherCycleInterval {
                weather.autoCycleAcc = 0
                let next: WeatherMode = (Cfg.weatherMode == .snow) ? .rain : .snow
                setWeatherMode(next, showNotice: false)
            }
        }

        // 2. 切入细雨时让已有积雪平滑融化变薄，切回飘雪再重新堆起
        if Cfg.weatherMode == .rain && !hasFullscreenApp {
            stepMeltSnowPiles(dt)
        }

        // 3. 细雨系统（雨滴、窗口溅水花、檐角滴水、大雨柔和远雷）
        stepRainSystem(dt)

        // 4. 小动物雨天迷你雨伞同步 + 偶发雨天小气泡
        syncBuddyUmbrellas()
        if Cfg.weatherMode == .rain && !hasFullscreenApp && !buddies.isEmpty {
            weather.rainBubbleAcc -= dt
            if weather.rainBubbleAcc <= 0 {
                weather.rainBubbleAcc = rnd(18, 32)
                if let b = buddies.first(where: { !$0.falling && $0.wallSide == 0 }) {
                    let lines = ["下雨啦，撑好小伞 ☂️", "听雨声好舒服呀 🌧️", "窗边在滴答滴答呢 💧"]
                    showSpeechBubble(lines.randomElement()!, at: CGPoint(x: b.x, y: b.y + 66), duration: 2.3)
                }
            }
        }
    }

    // MARK: - 积雪平滑融化

    private func stepMeltSnowPiles(_ dt: CGFloat) {
        weather.meltAcc += dt
        guard weather.meltAcc >= 0.08 else { return }
        let stepDt = weather.meltAcc
        weather.meltAcc = 0
        let meltRate: CGFloat = 4.2 * stepDt

        func melt(_ p: Pile) {
            var changed = false
            for i in 0..<p.count where p.h[i] > 0 {
                p.h[i] = max(0, p.h[i] - meltRate)
                changed = true
            }
            if changed { p.dirty = true; p.redraw() }
        }

        for p in piles.values { melt(p) }
        if let d = dockPile { melt(d) }
        if let g = ground { melt(g) }
    }

    // MARK: - 细雨系统（三层景深斜雨 + 窗口顶边溅水花 + 檐角滴水 + 大雨柔雷）

    private func obtainDrop() -> WeatherHub.Raindrop {
        weather.ensureTextures()
        let d = weather.dropPool.popLast() ?? WeatherHub.Raindrop(texture: weather.rainTex!)
        weather.rainRoot.addChild(d.node)
        weather.drops.append(d)
        return d
    }

    private func recycleDrop(at i: Int) {
        let d = weather.drops[i]
        d.node.removeFromParent()
        weather.drops.swapAt(i, weather.drops.count - 1)
        weather.drops.removeLast()
        weather.dropPool.append(d)
    }

    private func spawnRaindrop(y: CGFloat? = nil) {
        let d = obtainDrop()
        let r = CGFloat.random(in: 0...1)
        let depth: Int = r < 0.34 ? 0 : (r < 0.70 ? 1 : 2)
        d.inFront = (depth == 0) && CGFloat.random(in: 0...1) < 0.45
        let scale = max(0.65, min(1.5, Cfg.flakeSizeScale))
        switch depth {
        case 0:
            d.length = rnd(14, 21) * scale
            d.thickness = rnd(1.0, 1.35)
            d.vy = -rnd(420, 560) * (0.85 + Cfg.intensityFraction * 0.55)
            d.baseAlpha = rnd(0.24, 0.42)
            d.windFactor = 0.65
            d.node.zPosition = 1.5
        case 1:
            d.length = rnd(20, 30) * scale
            d.thickness = rnd(1.3, 1.75)
            d.vy = -rnd(580, 760) * (0.85 + Cfg.intensityFraction * 0.55)
            d.baseAlpha = rnd(0.42, 0.62)
            d.windFactor = 0.95
            d.node.zPosition = 3.5
        default:
            d.length = rnd(28, 42) * scale
            d.thickness = rnd(1.7, 2.2)
            d.vy = -rnd(780, 980) * (0.85 + Cfg.intensityFraction * 0.55)
            d.baseAlpha = rnd(0.58, 0.80)
            d.windFactor = 1.2
            d.node.zPosition = 7.4
        }
        d.node.size = CGSize(width: d.thickness * 3.0, height: d.length)
        d.node.alpha = d.baseAlpha
        d.node.position = CGPoint(x: rnd(-80, size.width + 80), y: y ?? (size.height + rnd(10, 60)))
    }

    private func stepRainSystem(_ dt: CGFloat) {
        let isRaining = snowfallEnabled && Cfg.weatherMode == .rain
        let windVx = Cfg.windBias * 260 + sin(t * 0.45) * 24

        var i = weather.drops.count - 1
        while i >= 0 {
            let d = weather.drops[i]
            var p = d.node.position
            let prevY = p.y
            let vx = windVx * d.windFactor
            p.x += vx * dt
            p.y += d.vy * dt
            d.node.zRotation = atan2(vx, -d.vy)

            var hitSurfaceY: CGFloat? = nil
            var gone = false

            if !hasFullscreenApp && p.y < prevY {
                if let dr = dockRect, p.x >= dr.minX && p.x <= dr.maxX {
                    let sy = dr.maxY + Cfg.dockTopOffset
                    if prevY >= sy && p.y < sy {
                        hitSurfaceY = sy
                        gone = true
                    }
                }
                if !gone && !d.inFront {
                    for item in order {
                        let r = item.rect
                        if p.x >= r.minX + 6 && p.x <= r.maxX - 6 && prevY >= r.maxY && p.y < r.maxY {
                            hitSurfaceY = r.maxY
                            gone = true
                            break
                        }
                    }
                }
                if !gone && p.y <= 3 {
                    hitSurfaceY = 3
                    gone = true
                }
            }

            if !gone {
                if !d.inFront {
                    for item in order where item.rect.contains(p) { gone = true; break }
                }
                if p.y < -40 || p.x < -140 || p.x > size.width + 140 { gone = true }
            }

            if gone {
                if let sy = hitSurfaceY, CGFloat.random(in: 0...1) < 0.34 {
                    spawnRainSplash(at: CGPoint(x: p.x, y: sy))
                }
                recycleDrop(at: i)
            } else {
                d.node.position = p
            }
            i -= 1
        }

        if isRaining {
            let maxDrops = Cfg.saveBattery ? min(110, Int(Double(Cfg.targetFlakes) * 0.45)) : max(45, Int(Double(Cfg.targetFlakes) * 0.55))
            let deficit = min(18, maxDrops - weather.drops.count)
            if deficit > 0 {
                for _ in 0..<deficit { spawnRaindrop() }
            }

            if !hasFullscreenApp && !order.isEmpty {
                weather.eaveDripAcc += dt
                if weather.eaveDripAcc >= rnd(0.55, 1.35) {
                    weather.eaveDripAcc = 0
                    if let win = order.randomElement() {
                        let cornerX = Bool.random() ? (win.rect.minX + 10) : (win.rect.maxX - 10)
                        spawnEaveDrip(at: CGPoint(x: cornerX, y: win.rect.maxY - 1))
                    }
                }
            }

            if Cfg.intensityFraction > 0.72 {
                weather.thunderCooldown -= dt
                if weather.thunderCooldown <= 0 {
                    weather.thunderCooldown = rnd(14, 28)
                    triggerSoftDistantThunder()
                }
            }
        }
    }

    private func spawnRainSplash(at pt: CGPoint) {
        guard weather.activeSplashes < 26 else { return }
        weather.activeSplashes += 1

        let splash = SKNode()
        splash.position = pt
        splash.zPosition = 7.6

        let ring = SKShapeNode(ellipseOf: CGSize(width: 9, height: 3.2))
        ring.fillColor = .clear
        ring.strokeColor = NSColor(calibratedRed: 0.84, green: 0.94, blue: 1.0, alpha: 0.72)
        ring.lineWidth = 1.0
        splash.addChild(ring)

        for side in [-1.0, 1.0] as [CGFloat] {
            let dot = SKShapeNode(circleOfRadius: 1.1)
            dot.fillColor = NSColor(calibratedRed: 0.90, green: 0.97, blue: 1.0, alpha: 0.85)
            dot.strokeColor = .clear
            splash.addChild(dot)
            dot.run(.sequence([
                .moveBy(x: side * rnd(4, 9), y: rnd(5, 10), duration: 0.14),
                .group([.moveBy(x: side * 2, y: -6, duration: 0.12), .fadeOut(withDuration: 0.12)]),
            ]))
        }

        weather.rainRoot.addChild(splash)
        ring.setScale(0.35)
        ring.run(.sequence([
            .group([.scaleX(to: 1.65, y: 1.2, duration: 0.24), .fadeOut(withDuration: 0.24)]),
            .run { [weak self] in
                splash.removeFromParent()
                self?.weather.activeSplashes -= 1
            }
        ]))
    }

    private func spawnEaveDrip(at pt: CGPoint) {
        let bead = SKShapeNode(ellipseOf: CGSize(width: 3.2, height: 5.2))
        bead.fillColor = NSColor(calibratedRed: 0.86, green: 0.95, blue: 1.0, alpha: 0.82)
        bead.strokeColor = NSColor(white: 1.0, alpha: 0.65)
        bead.lineWidth = 0.5
        bead.position = pt
        bead.zPosition = 7.5
        weather.rainRoot.addChild(bead)

        bead.setScale(0.35)
        let drop = SKAction.moveBy(x: Cfg.windBias * 18, y: -rnd(85, 160), duration: 0.42)
        drop.timingMode = .easeIn
        bead.run(.sequence([
            .scale(to: 1.0, duration: 0.28),
            .group([drop, .fadeOut(withDuration: 0.42)]),
            .removeFromParent()
        ]))
    }

    private func triggerSoftDistantThunder() {
        if weather.thunderFlashNode == nil {
            let band = SKSpriteNode(color: NSColor(calibratedRed: 0.82, green: 0.90, blue: 1.0, alpha: 1),
                                    size: CGSize(width: size.width, height: max(180, size.height * 0.28)))
            band.anchorPoint = CGPoint(x: 0, y: 1)
            band.position = CGPoint(x: 0, y: size.height)
            band.blendMode = .add
            band.alpha = 0
            band.zPosition = -3.8
            addChild(band)
            weather.thunderFlashNode = band
        }
        guard let band = weather.thunderFlashNode else { return }
        band.size = CGSize(width: size.width, height: max(180, size.height * 0.28))
        band.position = CGPoint(x: 0, y: size.height)
        band.removeAllActions()
        band.run(.sequence([
            .fadeAlpha(to: 0.16, duration: 0.06),
            .fadeAlpha(to: 0.03, duration: 0.09),
            .fadeAlpha(to: 0.12, duration: 0.05),
            .fadeOut(withDuration: 0.36),
        ]))
        for b in buddies where !b.falling && b.wallSide == 0 && CGFloat.random(in: 0...1) < 0.35 {
            b.vy = 95
            b.falling = true
        }
    }

    // MARK: - 小动物雨天自动撑起迷你绘本小雨伞

    func syncBuddyUmbrellas() {
        let shouldShow = (Cfg.weatherMode == .rain) && snowfallEnabled && !hasFullscreenApp
        var aliveIDs = Set<ObjectIdentifier>()

        for (idx, b) in buddies.enumerated() {
            let id = ObjectIdentifier(b)
            aliveIDs.insert(id)
            let showForBuddy = shouldShow && !b.hasParachute && b.wallSide == 0 && b.ladderProgress < 0
            if showForBuddy {
                if let umb = weather.umbrellas[id] {
                    umb.isHidden = false
                    umb.zRotation = sin(t * 2.2 + CGFloat(idx)) * 0.05 + Cfg.windBias * 0.14
                } else {
                    let umb = WeatherHub.makeMiniUmbrellaNode(style: idx)
                    umb.position = CGPoint(x: 2, y: 42)
                    umb.setScale(0.1)
                    b.body.addChild(umb)
                    umb.run(.scale(to: 1.0, duration: 0.22))
                    weather.umbrellas[id] = umb
                }
            } else if let umb = weather.umbrellas[id] {
                umb.removeFromParent()
                weather.umbrellas.removeValue(forKey: id)
            }
        }

        for (id, umb) in weather.umbrellas where !aliveIDs.contains(id) {
            umb.removeFromParent()
            weather.umbrellas.removeValue(forKey: id)
        }
    }
}
