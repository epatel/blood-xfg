import AppKit
import WebKit

/// A window with the editor of one database.
@MainActor
final class EditorWindow: NSWindowController {
    let database: URL
    var closed: (() -> Void)?

    private let server: Server
    private let web: WKWebView
    private var sheet: FoldersSheet?
    /// Where each download goes when it is complete.
    private var downloads: [ObjectIdentifier: (part: URL, to: URL)] = [:]
    private static var corner = NSPoint.zero

    init(database: URL) {
        self.database = database
        server = Server(database: database)
        let settings = WKWebViewConfiguration()
        settings.websiteDataStore = .nonPersistent()
        web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1200, height: 800), configuration: settings)
        let window = NSWindow(contentRect: web.frame, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        super.init(window: window)
        window.title = database.lastPathComponent
        window.subtitle = (database.deletingLastPathComponent().path as NSString).abbreviatingWithTildeInPath
        window.representedURL = database
        window.contentView = web
        window.minSize = NSSize(width: 480, height: 320)
        window.delegate = self
        window.isReleasedWhenClosed = false
        window.center()
        window.setFrameUsingName("editor")
        window.setFrameAutosaveName("editor")
        Self.corner = window.cascadeTopLeft(from: Self.corner)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.allowsBackForwardNavigationGestures = true
        web.pageZoom = Self.zoom
        server.stopped = { [weak self] in self?.serverStopped($0) }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    // MARK: The server

    func start() async {
        do {
            web.load(URLRequest(url: try await server.start(FolderStore.folders(of: database))))
        } catch {
            await cannotStart(error)
        }
    }

    private func cannotStart(_ error: Error) async {
        let hasFolders = FolderStore.folders(of: database) != Folders()
        let other = hasFolders ? "Change Folders…" : nil
        if await ask("xfg cannot open “\(database.lastPathComponent)”.", error.localizedDescription, "Close", other) {
            close()
        } else {
            showFolders(nil)
        }
    }

    private func serverStopped(_ message: String) {
        Task {
            if await ask("The editor of “\(database.lastPathComponent)” stopped.", message, "Start Again", "Close") {
                await start()
            } else {
                close()
            }
        }
    }

    // MARK: Values that are not saved

    /// Asks if the page has values that are not saved. A browser does this by itself, with the same event.
    func mayLeave() async -> Bool {
        let question = "!dispatchEvent(new Event('beforeunload', { cancelable: true }))"
        guard (try? await web.evaluateJavaScript(question)) as? Bool == true else { return true }
        window?.makeKeyAndOrderFront(nil)
        return await !ask("You have changes that are not saved.", "If you continue, you lose them.", "Keep Editing", "Discard Changes")
    }

    /// True if the user selects the first button.
    private func ask(_ title: String, _ text: String, _ first: String, _ second: String?) async -> Bool {
        guard let window else { return true }
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.addButton(withTitle: first)
        if let second { alert.addButton(withTitle: second) }
        return await alert.beginSheetModal(for: window) == .alertFirstButtonReturn
    }

    // MARK: Menu

    @objc func showFolders(_ sender: Any?) {
        guard let window, sheet == nil else { return }
        let old = FolderStore.folders(of: database)
        let sheet = FoldersSheet(old, near: database.deletingLastPathComponent())
        self.sheet = sheet
        sheet.show(on: window) { [weak self] new in
            guard let self else { return }
            self.sheet = nil
            Task { await self.use(new, instead: old) }
        }
    }

    private func use(_ new: Folders?, instead old: Folders) async {
        let runs = server.processID != nil
        if let new, new != old {
            if runs, !(await mayLeave()) { return }
            FolderStore.save(new, of: database)
            await start()
        } else if !runs {
            close()
        }
    }

    @objc func reloadPage(_ sender: Any?) { web.reload() }
    @objc func goBack(_ sender: Any?) { web.goBack() }
    @objc func goForward(_ sender: Any?) { web.goForward() }
    @objc func openInBrowser(_ sender: Any?) { if let url = web.url { NSWorkspace.shared.open(url) } }
    @objc func zoomIn(_ sender: Any?) { zoom(to: web.pageZoom * 1.1) }
    @objc func zoomOut(_ sender: Any?) { zoom(to: web.pageZoom / 1.1) }
    @objc func actualSize(_ sender: Any?) { zoom(to: 1) }

    private static var zoom: Double {
        let saved = UserDefaults.standard.double(forKey: "zoom")
        return saved == 0 ? 1 : saved
    }

    private func zoom(to size: Double) {
        web.pageZoom = min(max(size, 0.5), 3)
        UserDefaults.standard.set(web.pageZoom, forKey: "zoom")
    }
}

extension EditorWindow: NSMenuItemValidation {
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        switch item.action {
        case #selector(goBack): return web.canGoBack
        case #selector(goForward): return web.canGoForward
        default: return true
        }
    }
}

extension EditorWindow: NSWindowDelegate {
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        Task { if await mayLeave() { close() } }
        return false
    }

    func windowWillClose(_ notification: Notification) {
        server.stop()
        closed?()
    }
}

extension EditorWindow: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        if action.shouldPerformDownload { return .download }
        guard let url = action.request.url else { return .cancel }
        if !isEditor(url) {
            if action.navigationType == .linkActivated { openOutside(url) }
            return url.scheme == "about" ? .allow : .cancel
        }
        let leaves: [WKNavigationType] = [.linkActivated, .backForward, .reload]
        if leaves.contains(action.navigationType) && !isSamePage(url), !(await mayLeave()) { return .cancel }
        return .allow
    }

    func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse) async -> WKNavigationResponsePolicy {
        let sent = (response.response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Disposition") ?? ""
        return sent.hasPrefix("attachment") || !response.canShowMIMEType ? .download : .allow
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) { download.delegate = self }
    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) { download.delegate = self }
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }

    /// A link that asks for a new window.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url { openOutside(url) }
        return nil
    }

    private func isEditor(_ url: URL) -> Bool {
        guard let here = web.url else { return true }
        return url.scheme == here.scheme && url.host == here.host && url.port == here.port
    }

    /// A link to a part of the page that is shown.
    private func isSamePage(_ url: URL) -> Bool {
        url.fragment != nil && url.absoluteString.split(separator: "#").first == web.url?.absoluteString.split(separator: "#").first
    }

    private func openOutside(_ url: URL) {
        if ["http", "https"].contains(url.scheme) { NSWorkspace.shared.open(url) }
    }
}

extension EditorWindow: WKDownloadDelegate {
    func download(_ download: WKDownload, decideDestinationUsing response: URLResponse, suggestedFilename: String) async -> URL? {
        guard let window else { return nil }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = suggestedFilename
        guard await panel.beginSheetModal(for: window) == .OK, let to = panel.url else { return nil }
        // Not directly to `to`: an error must not damage a file that is there.
        let part = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        downloads[ObjectIdentifier(download)] = (part, to)
        return part
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let (part, to) = downloads.removeValue(forKey: ObjectIdentifier(download)) else { return }
        do {
            if FileManager.default.fileExists(atPath: to.path) {
                _ = try FileManager.default.replaceItemAt(to, withItemAt: part)
            } else {
                try FileManager.default.moveItem(at: part, to: to)
            }
        } catch {
            Task { _ = await ask("xfg cannot save “\(to.lastPathComponent)”.", error.localizedDescription, "OK", nil) }
        }
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        // Without a place there is no error: the user cancelled.
        guard let (part, to) = downloads.removeValue(forKey: ObjectIdentifier(download)) else { return }
        try? FileManager.default.removeItem(at: part)
        Task { _ = await ask("xfg cannot save “\(to.lastPathComponent)”.", error.localizedDescription, "OK", nil) }
    }
}
