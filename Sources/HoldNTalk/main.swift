import AppKit

// Menu bar only: no Dock icon, no main window.
// Top-level code runs on the main thread, but the compiler doesn't treat it as
// main-actor-isolated here, so say so explicitly.
MainActor.assumeIsolated {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
