import AppKit

extension NSWindow {
    /// Shows a view with space around it, and makes the window as large as that needs.
    func setContent(_ view: NSView, margin: CGFloat, sides: CGFloat) {
        let around = NSView()
        view.translatesAutoresizingMaskIntoConstraints = false
        around.addSubview(view)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: around.topAnchor, constant: margin),
            view.bottomAnchor.constraint(equalTo: around.bottomAnchor, constant: -margin),
            view.leadingAnchor.constraint(equalTo: around.leadingAnchor, constant: sides),
            view.trailingAnchor.constraint(equalTo: around.trailingAnchor, constant: -sides),
        ])
        contentView = around
        setContentSize(around.fittingSize)
    }
}
