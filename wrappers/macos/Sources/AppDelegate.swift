import AppKit
import UniformTypeIdentifiers

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var editors: [EditorWindow] = []
    private let start = StartWindow()
    private let types = [UTType(filenameExtension: "db")].compactMap { $0 }

    // MARK: Start and end

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.activate()
        showStart()
    }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { showStart() }
        return true
    }

    func application(_ app: NSApplication, open urls: [URL]) { urls.forEach(open) }

    func applicationShouldTerminate(_ app: NSApplication) -> NSApplication.TerminateReply {
        if editors.isEmpty { return .terminateNow }
        Task {
            for editor in editors {
                guard await editor.mayLeave() else { return app.reply(toApplicationShouldTerminate: false) }
            }
            editors.forEach { $0.close() }
            app.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    private func showStart() {
        if editors.isEmpty { start.show() }
    }

    // MARK: Databases

    /// Shows a database. One that is open already comes to the front.
    func open(_ file: URL) {
        let database = file.resolvingSymlinksInPath()
        start.close()
        if let editor = editor(of: database) {
            editor.showWindow(nil)
            return
        }
        let editor = EditorWindow(database: database)
        editors.append(editor)
        editor.closed = { [weak self, weak editor] in
            self?.editors.removeAll { $0 === editor }
        }
        editor.showWindow(nil)
        NSDocumentController.shared.noteNewRecentDocumentURL(database)
        Task { await editor.start() }
    }

    private func editor(of database: URL) -> EditorWindow? { editors.first { $0.database == database } }

    @objc func openDatabase(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = types
        panel.allowsOtherFileTypes = true
        panel.allowsMultipleSelection = true
        if panel.runModal() == .OK { panel.urls.forEach(open) }
    }

    @objc func newDatabase(_ sender: Any?) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = types
        panel.nameFieldStringValue = "xfg.db"
        guard panel.runModal() == .OK, let file = panel.url else { return }
        Task {
            do {
                try await make(file.resolvingSymlinksInPath())
                open(file)
            } catch {
                let alert = NSAlert()
                alert.messageText = "xfg cannot make “\(file.lastPathComponent)”."
                alert.informativeText = error.localizedDescription
                alert.runModal()
            }
        }
    }

    /// Makes a database. If the user agreed to replace a file, the old one goes to the Trash.
    private func make(_ database: URL) async throws {
        if editor(of: database) != nil { throw Failure(message: "This database is open. Close it first.") }
        for end in ["", "-wal", "-shm"] {
            let old = URL(fileURLWithPath: database.path + end)
            if FileManager.default.fileExists(atPath: old.path) { try FileManager.default.trashItem(at: old, resultingItemURL: nil) }
        }
        try await Tools.create(database)
    }

    @objc func openRecent(_ sender: NSMenuItem) {
        if let url = sender.representedObject as? URL { open(url) }
    }

    @objc func showGuide(_ sender: Any?) { NSWorkspace.shared.open(URL(string: "https://epatel.github.io/blood-xfg/")!) }
}

extension AppDelegate: NSMenuDelegate {
    /// Fills "Open Recent".
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        for url in NSDocumentController.shared.recentDocumentURLs {
            let item = NSMenuItem(title: url.lastPathComponent, action: #selector(openRecent), keyEquivalent: "")
            item.representedObject = url
            item.toolTip = url.path
            menu.addItem(item)
        }
        if menu.items.isEmpty { return }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Clear Menu", action: #selector(NSDocumentController.clearRecentDocuments), keyEquivalent: "").target = NSDocumentController.shared
    }
}
