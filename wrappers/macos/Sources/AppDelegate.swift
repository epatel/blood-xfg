import AppKit
import UniformTypeIdentifiers

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var editors: [EditorWindow] = []
    private let start = StartWindow()
    private let types = [UTType(filenameExtension: "db")].compactMap { $0 }
    private let text = [UTType(filenameExtension: "xfg")].compactMap { $0 }

    // MARK: Start and end

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.activate()
        showStart()
    }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { showStart() }
        return true
    }

    func application(_ app: NSApplication, open urls: [URL]) { show(urls) }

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

    /// Opens databases, and imports text. A `.xfg` file is a part of its folder, thus the app imports the folder.
    private func show(_ files: [URL]) {
        var folders: [URL] = []
        for file in files {
            if file.hasDirectoryPath {
                folders.append(file)
            } else if file.pathExtension.lowercased() == "xfg" {
                folders.append(file.deletingLastPathComponent())
            } else {
                open(file)
            }
        }
        let different = NSOrderedSet(array: folders.map(\.standardizedFileURL)).array as? [URL] ?? []
        if different.isEmpty { return }
        // Later, because macOS can call this before the start of the app is complete.
        Task { for folder in different { await importText(folder) } }
    }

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
        panel.allowedContentTypes = types + text
        panel.allowsOtherFileTypes = true
        panel.allowsMultipleSelection = true
        if panel.runModal() == .OK { show(panel.urls) }
    }

    @objc func importText(_ sender: Any?) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = text
        panel.canChooseDirectories = true
        panel.message = "Select a folder with a model as text, or a .xfg file in it."
        panel.prompt = "Import"
        if panel.runModal() == .OK { show(panel.urls) }
    }

    /// Asks where to save the database, makes it from the text in the folder, and opens it.
    private func importText(_ folder: URL) async {
        let panel = NSSavePanel(), name = folder.lastPathComponent
        panel.allowedContentTypes = types
        // Not in the folder itself: an export replaces that folder.
        panel.directoryURL = folder.deletingLastPathComponent()
        panel.nameFieldStringValue = "\(name).db"
        panel.message = "xfg makes a new database from all the .xfg files in “\(name)”, and from its templates. The text does not change."
        panel.prompt = "Import"
        guard panel.runModal() == .OK, let file = panel.url else { return }
        await makeAndOpen(file, from: folder)
    }

    @objc func newDatabase(_ sender: Any?) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = types
        panel.nameFieldStringValue = "xfg.db"
        guard panel.runModal() == .OK, let file = panel.url else { return }
        Task { await makeAndOpen(file) }
    }

    private func makeAndOpen(_ file: URL, from folder: URL? = nil) async {
        do {
            try await make(file.resolvingSymlinksInPath(), from: folder)
            open(file)
        } catch {
            let alert = NSAlert()
            alert.messageText = "xfg cannot make “\(file.lastPathComponent)”."
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    /// Makes a database, empty or from the text in a folder. If the user agreed to replace a file, the old one goes to the Trash.
    private func make(_ database: URL, from folder: URL?) async throws {
        if editor(of: database) != nil { throw Failure(message: "This database is open. Close it first.") }
        // First the new one, so that an error in the text does not remove the old one.
        var fresh: URL?
        if let folder { fresh = try await Tools.importText(folder, near: database) }
        for end in ["", "-wal", "-shm"] {
            let old = URL(fileURLWithPath: database.path + end)
            if FileManager.default.fileExists(atPath: old.path) { try FileManager.default.trashItem(at: old, resultingItemURL: nil) }
        }
        guard let fresh else { return try await Tools.create(database) }
        try FileManager.default.moveItem(at: fresh, to: database)
        try? FileManager.default.removeItem(at: fresh.deletingLastPathComponent())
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
