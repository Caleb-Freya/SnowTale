import Cocoa

// Single-instance guard: launching the app again (e.g. double-clicking WinterIsComing.app
// while it already snows) must not spawn a second overlay
let lockFD = open("/tmp/winter-is-coming.\(getuid()).lock", O_CREAT | O_RDWR, 0o644)
if lockFD >= 0 && flock(lockFD, LOCK_EX | LOCK_NB) != 0 {
    DistributedNotificationCenter.default().postNotificationName(
        NSNotification.Name("com.snowtale.openPanel"),
        object: nil,
        userInfo: nil,
        deliverImmediately: true
    )
    print("❄︎ 冬雪已经在飘了 — 已唤醒控制面板。")
    exit(0)
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)   // no Dock icon
    app.run()
}
