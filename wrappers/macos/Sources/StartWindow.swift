import AppKit

/// The window without a database: makes one, or opens one.
@MainActor
final class StartWindow: NSWindowController {
    private static let mostRecent = 5
    private var recent: [URL] = []

    init() {
        let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable], backing: .buffered, defer: false)
        super.init(window: window)
        window.title = "xfg"
        window.isReleasedWhenClosed = false
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError() }

    func show() {
        recent = Array(NSDocumentController.shared.recentDocumentURLs.prefix(Self.mostRecent))
        let picture = NSImageView(image: NSApp.applicationIconImage)
        picture.widthAnchor.constraint(equalToConstant: 96).isActive = true
        picture.heightAnchor.constraint(equalToConstant: 96).isActive = true
        let open = NSButton(title: "Open Database…", target: nil, action: #selector(AppDelegate.openDatabase))
        open.keyEquivalent = "\r"
        let make = NSButton(title: "New Database…", target: nil, action: #selector(AppDelegate.newDatabase))
        let text = NSButton(title: "Import Text…", target: nil, action: #selector(AppDelegate.importText(_:)))
        var views: [NSView] = [picture, NSStackView(views: [make, text, open])]
        if !recent.isEmpty {
            let title = NSTextField(labelWithString: "Recent")
            title.textColor = .secondaryLabelColor
            views += [title] + recent.enumerated().map(button)
        }
        let all = NSStackView(views: views)
        all.orientation = .vertical
        all.spacing = 10
        all.setCustomSpacing(18, after: picture)
        window?.setContent(all, margin: 24, sides: 48)
        window?.center()
        showWindow(nil)
    }

    private func button(_ i: Int, _ url: URL) -> NSView {
        let folder = url.deletingLastPathComponent().lastPathComponent
        let one = NSButton(title: "\(folder)/\(url.lastPathComponent)", target: self, action: #selector(openRecent))
        one.isBordered = false
        one.contentTintColor = .linkColor
        one.tag = i
        one.toolTip = url.path
        return one
    }

    @objc private func openRecent(_ sender: NSButton) { (NSApp.delegate as? AppDelegate)?.open(recent[sender.tag]) }
}
