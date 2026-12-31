import AppKit

/// Asks for the folders of a database.
@MainActor
final class FoldersSheet: NSObject {
    private var folders: Folders
    private let near: URL
    private let window = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: false)
    private var rows: [Row] = []
    private var done: ((Folders?) -> Void)?

    /// One line of the sheet.
    @MainActor private struct Row {
        let title: String
        let help: String
        let isFolder: Bool
        let part: WritableKeyPath<Folders, String>
        let path = NSTextField(labelWithString: "")
        let choose = NSButton(title: "Choose…", target: nil, action: nil)
        let remove = NSButton(title: "Remove", target: nil, action: nil)
    }

    init(_ folders: Folders, near: URL) {
        self.folders = folders
        self.near = near
        super.init()
        rows = [
            Row(title: "Files:", help: "“Generate” writes the files here, and replaces all of the folder.", isFolder: true, part: \.out),
            Row(title: "Script:", help: "Optional. A shell script that writes the files, if xfg gen is not sufficient.", isFolder: false, part: \.script),
            Row(title: "Text:", help: "Optional. “Generate” also writes the model as text here, for Git.", isFolder: true, part: \.text),
        ]
        build()
        update()
    }

    /// Calls `done` with the new folders, or with nil if the user cancels.
    func show(on parent: NSWindow, done: @escaping (Folders?) -> Void) {
        self.done = done
        parent.beginSheet(window)
    }

    private func build() {
        let grid = NSGridView()
        grid.rowSpacing = 6
        grid.columnSpacing = 8
        for (i, row) in rows.enumerated() {
            for (button, action) in [(row.choose, #selector(choose)), (row.remove, #selector(remove))] {
                button.target = self
                button.action = action
                button.tag = i
                button.setAccessibilityLabel("\(button.title) \(row.title)")
            }
            row.path.lineBreakMode = .byTruncatingMiddle
            row.path.widthAnchor.constraint(equalToConstant: 340).isActive = true
            let help = NSTextField(labelWithString: row.help)
            help.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
            help.textColor = .secondaryLabelColor
            grid.addRow(with: [NSTextField(labelWithString: row.title), row.path, row.choose, row.remove])
            let line = grid.addRow(with: [NSGridCell.emptyContentView, help])
            line.mergeCells(in: NSRange(location: 1, length: 3))
            line.bottomPadding = 10
        }
        grid.column(at: 0).xPlacement = .trailing
        grid.rowAlignment = .firstBaseline

        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancel))
        cancel.keyEquivalent = "\u{1b}"
        let save = NSButton(title: "Save", target: self, action: #selector(save))
        save.keyEquivalent = "\r"
        let space = NSView()
        space.setContentHuggingPriority(.init(1), for: .horizontal)
        let buttons = NSStackView(views: [space, cancel, save])
        let all = NSStackView(views: [grid, buttons])
        all.orientation = .vertical
        all.alignment = .trailing
        buttons.widthAnchor.constraint(equalTo: grid.widthAnchor).isActive = true
        all.spacing = 14
        window.setContent(all, margin: 20, sides: 20)
    }

    private func update() {
        for row in rows {
            let path = folders[keyPath: row.part]
            row.path.stringValue = path.isEmpty ? "Not set" : (path as NSString).abbreviatingWithTildeInPath
            row.path.textColor = path.isEmpty ? .secondaryLabelColor : .labelColor
            row.path.toolTip = path
            row.remove.isEnabled = !path.isEmpty
        }
        rows[1].choose.isEnabled = !folders.out.isEmpty
    }

    @objc private func choose(_ sender: NSButton) {
        let row = rows[sender.tag], panel = NSOpenPanel(), now = folders[keyPath: row.part]
        panel.canChooseDirectories = row.isFolder
        panel.canChooseFiles = !row.isFolder
        panel.canCreateDirectories = row.isFolder
        panel.message = row.help
        panel.directoryURL = now.isEmpty ? near : URL(fileURLWithPath: now).deletingLastPathComponent()
        panel.beginSheetModal(for: window) { [weak self] answer in
            guard answer == .OK, let self, let url = panel.url else { return }
            self.folders[keyPath: row.part] = url.path
            self.update()
        }
    }

    @objc private func remove(_ sender: NSButton) {
        folders[keyPath: rows[sender.tag].part] = ""
        if folders.out.isEmpty { folders.script = "" }
        update()
    }

    @objc private func save(_ sender: Any?) { end(folders) }
    @objc private func cancel(_ sender: Any?) { end(nil) }

    private func end(_ answer: Folders?) {
        window.sheetParent?.endSheet(window)
        window.orderOut(nil)
        done?(answer)
        done = nil
    }
}
