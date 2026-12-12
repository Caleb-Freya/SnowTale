import Cocoa
import AVFoundation

/// 温柔细雨白噪音合成器（预生成无缝循环双声道粉红雨声缓冲，零音频文件依赖、极低 CPU）
@MainActor final class RainAmbience {
    static let shared = RainAmbience()

    private var engine: AVAudioEngine?
    private var player: AVAudioPlayerNode?
    private var buffer: AVAudioPCMBuffer?
    private var isPlaying = false
    private var currentVolume: Float = 0.0
    private var targetVolume: Float = 0.0
    private var fadeTimer: Timer?

    private init() {}

    func sync(active: Bool, intensity: CGFloat) {
        let shouldPlay = active && Cfg.rainSoundEnabled
        if shouldPlay {
            let clamped = max(0.0, min(1.0, Float(intensity)))
            targetVolume = 0.08 + clamped * 0.16
            if !isPlaying { startPlayback() }
        } else {
            targetVolume = 0.0
        }
        ensureFadeTimer()
    }

    func stopImmediately() {
        fadeTimer?.invalidate()
        fadeTimer = nil
        targetVolume = 0
        currentVolume = 0
        player?.stop()
        engine?.pause()
        isPlaying = false
    }

    private func startPlayback() {
        ensureEngineAndBuffer()
        guard let engine = engine, let player = player, let buf = buffer else { return }
        do {
            if !engine.isRunning { try engine.start() }
            player.volume = currentVolume
            player.stop()
            player.scheduleBuffer(buf, at: nil, options: .loops, completionHandler: nil)
            player.play()
            isPlaying = true
        } catch {
            isPlaying = false
        }
    }

    private func ensureFadeTimer() {
        guard fadeTimer == nil else { return }
        fadeTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.stepFade()
            }
        }
    }

    private func stepFade() {
        let diff = targetVolume - currentVolume
        if abs(diff) < 0.004 {
            currentVolume = targetVolume
            player?.volume = currentVolume
            if targetVolume <= 0.001 && isPlaying {
                player?.stop()
                engine?.pause()
                isPlaying = false
            }
            fadeTimer?.invalidate()
            fadeTimer = nil
            return
        }
        currentVolume += diff * 0.16
        player?.volume = currentVolume
    }

    private func ensureEngineAndBuffer() {
        if engine != nil && buffer != nil { return }
        let sampleRate = 44_100.0
        let seconds = 6.0
        let totalFrames = Int(sampleRate * seconds)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 2),
              let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(totalFrames)),
              let ch0 = buf.floatChannelData?[0],
              let ch1 = buf.floatChannelData?[1] else { return }
        buf.frameLength = AVAudioFrameCount(totalFrames)

        // 生成双声道温暖粉红雨声（Paul Kellet 粉红滤噪 + 轻柔高切平滑 + 偶发细碎雨滴声）
        var seed: UInt64 = 0x5A17_2026_1212
        func nextWhite() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let u = Double((seed >> 11) & 0x1FFFFF) / Double(0x1FFFFF)
            return u * 2.0 - 1.0
        }

        var rawL = [Double](repeating: 0, count: totalFrames)
        var rawR = [Double](repeating: 0, count: totalFrames)

        func fillChannel(_ arr: inout [Double]) {
            var b0 = 0.0, b1 = 0.0, b2 = 0.0, b3 = 0.0, b4 = 0.0, b5 = 0.0, b6 = 0.0
            var lp = 0.0
            var hp = 0.0
            for i in 0..<totalFrames {
                let w = nextWhite()
                b0 = 0.99886 * b0 + w * 0.0555179
                b1 = 0.99332 * b1 + w * 0.0750759
                b2 = 0.96900 * b2 + w * 0.1538520
                b3 = 0.86650 * b3 + w * 0.3104856
                b4 = 0.55000 * b4 + w * 0.5329522
                b5 = -0.7616 * b5 - w * 0.0168980
                let pink = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362) * 0.045
                b6 = w * 0.115926
                // 柔和高切 + 极低频去轰鸣，留下干净治愈的细雨沙沙声
                lp += (pink - lp) * 0.24
                hp += (lp - hp) * 0.012
                arr[i] = lp - hp
            }
            // 点缀几颗极轻的雨珠轻敲檐角泛音
            for _ in 0..<42 {
                let pos = Int((nextWhite() * 0.5 + 0.5) * Double(totalFrames - 2400))
                let freq = 950.0 + (nextWhite() * 0.5 + 0.5) * 1450.0
                let amp = 0.018 + (nextWhite() * 0.5 + 0.5) * 0.020
                for k in 0..<1800 {
                    let t = Double(k) / sampleRate
                    let env = exp(-t * 68.0) * min(1.0, t / 0.002)
                    arr[pos + k] += sin(2.0 * .pi * freq * t) * env * amp
                }
            }
            // 首尾 0.35 秒交叉淡化，保证 6 秒循环完全无缝
            let xfade = Int(sampleRate * 0.35)
            for i in 0..<xfade {
                let frac = Double(i) / Double(xfade)
                let a = arr[i]
                let b = arr[totalFrames - xfade + i]
                arr[i] = a * frac + b * (1.0 - frac)
            }
        }

        fillChannel(&rawL)
        fillChannel(&rawR)
        for i in 0..<totalFrames {
            ch0[i] = Float(max(-0.9, min(0.9, rawL[i])))
            ch1[i] = Float(max(-0.9, min(0.9, rawR[i])))
        }

        let eng = AVAudioEngine()
        let pl = AVAudioPlayerNode()
        eng.attach(pl)
        eng.connect(pl, to: eng.mainMixerNode, format: format)
        engine = eng
        player = pl
        buffer = buf
    }
}
