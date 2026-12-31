import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.mainMenu = Menu.make(recent: delegate)
app.run()
