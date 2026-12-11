import AppKit

let app = NSApplication.shared
// Accessory: no Dock icon and no app menu, only the status item. The bundle's
// LSUIElement does the same at launch; this covers `swift run`.
app.setActivationPolicy(.accessory)
let controller = ClockController()
app.run()
