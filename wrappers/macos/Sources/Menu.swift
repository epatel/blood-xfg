import AppKit

/// The menu bar.
@MainActor
enum Menu {
    static func make(recent: NSMenuDelegate) -> NSMenu {
        let bar = NSMenu()
        for menu in [app(), file(recent), edit(), view(), window(), help()] {
            let item = NSMenuItem()
            item.submenu = menu
            bar.addItem(item)
        }
        return bar
    }

    /// An item. An upper-case key also needs Shift.
    private static func add(_ menu: NSMenu, _ title: String, _ action: Selector, _ key: String = "", _ extra: NSEvent.ModifierFlags = []) {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = extra.union(.command)
    }

    private static func app() -> NSMenu {
        let menu = NSMenu(title: "xfg")
        add(menu, "About xfg", #selector(NSApplication.orderFrontStandardAboutPanel(_:)))
        menu.addItem(.separator())
        add(menu, "Hide xfg", #selector(NSApplication.hide), "h")
        add(menu, "Hide Others", #selector(NSApplication.hideOtherApplications), "h", .option)
        add(menu, "Show All", #selector(NSApplication.unhideAllApplications))
        menu.addItem(.separator())
        add(menu, "Quit xfg", #selector(NSApplication.terminate), "q")
        return menu
    }

    private static func file(_ recent: NSMenuDelegate) -> NSMenu {
        let menu = NSMenu(title: "File")
        add(menu, "New Database…", #selector(AppDelegate.newDatabase), "n")
        add(menu, "Open Database…", #selector(AppDelegate.openDatabase), "o")
        add(menu, "Import Text…", #selector(AppDelegate.importText(_:)), "I")
        let item = menu.addItem(withTitle: "Open Recent", action: nil, keyEquivalent: "")
        item.submenu = NSMenu(title: "Open Recent")
        item.submenu?.delegate = recent
        menu.addItem(.separator())
        add(menu, "Folders for “Generate”…", #selector(EditorWindow.showFolders), ",")
        add(menu, "Open in Browser", #selector(EditorWindow.openInBrowser))
        menu.addItem(.separator())
        add(menu, "Close", #selector(NSWindow.performClose), "w")
        return menu
    }

    private static func edit() -> NSMenu {
        let menu = NSMenu(title: "Edit")
        add(menu, "Undo", Selector(("undo:")), "z")
        add(menu, "Redo", Selector(("redo:")), "Z")
        menu.addItem(.separator())
        add(menu, "Cut", #selector(NSText.cut), "x")
        add(menu, "Copy", #selector(NSText.copy(_:)), "c")
        add(menu, "Paste", #selector(NSText.paste), "v")
        add(menu, "Select All", #selector(NSText.selectAll), "a")
        return menu
    }

    private static func view() -> NSMenu {
        let menu = NSMenu(title: "View")
        add(menu, "Back", #selector(EditorWindow.goBack), "[")
        add(menu, "Forward", #selector(EditorWindow.goForward), "]")
        add(menu, "Reload", #selector(EditorWindow.reloadPage), "r")
        menu.addItem(.separator())
        add(menu, "Actual Size", #selector(EditorWindow.actualSize), "0")
        add(menu, "Zoom In", #selector(EditorWindow.zoomIn), "+")
        add(menu, "Zoom Out", #selector(EditorWindow.zoomOut), "-")
        menu.addItem(.separator())
        add(menu, "Enter Full Screen", #selector(NSWindow.toggleFullScreen), "f", .control)
        return menu
    }

    private static func window() -> NSMenu {
        let menu = NSMenu(title: "Window")
        add(menu, "Minimize", #selector(NSWindow.performMiniaturize), "m")
        add(menu, "Zoom", #selector(NSWindow.performZoom))
        NSApp.windowsMenu = menu
        return menu
    }

    private static func help() -> NSMenu {
        let menu = NSMenu(title: "Help")
        add(menu, "xfg Guide", #selector(AppDelegate.showGuide), "?")
        NSApp.helpMenu = menu
        return menu
    }
}
