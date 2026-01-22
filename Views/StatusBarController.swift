import Cocoa
import SwiftUI
import Combine

@MainActor
class StatusBarController {
    private var statusItem: NSStatusItem
    private var popover: NSPopover
    private var cancellables = Set<AnyCancellable>()

    init() {
        // Create status bar item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        // Create popover
        popover = NSPopover()
        popover.contentSize = NSSize(width: 320, height: 400)
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: PopoverView())

        // Setup button
        if let button = statusItem.button {
            button.title = "..."
            button.action = #selector(togglePopover)
            button.target = self
        }

        // Observe usage changes
        UsageManager.shared.$usage
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.updateStatusBar()
                }
            }
            .store(in: &cancellables)

        UsageManager.shared.$isLoading
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.updateStatusBar()
                }
            }
            .store(in: &cancellables)

        UsageManager.shared.$error
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor in
                    self?.updateStatusBar()
                }
            }
            .store(in: &cancellables)
    }

    private func updateStatusBar() {
        guard let button = statusItem.button else { return }

        let text = UsageManager.shared.statusBarText
        let color = UsageManager.shared.statusBarColor

        // Create attributed string with icon and text
        let attributedString = NSMutableAttributedString()

        // Add Claude icon (using a simple circle as indicator)
        let iconAttachment = NSTextAttachment()
        let iconSize: CGFloat = 10

        let iconColor: NSColor
        switch color {
        case .normal:
            iconColor = .systemGreen
        case .warning:
            iconColor = .systemOrange
        case .critical:
            iconColor = .systemRed
        }

        // Create a simple circle image
        let iconImage = NSImage(size: NSSize(width: iconSize, height: iconSize), flipped: false) { rect in
            iconColor.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
            return true
        }
        iconImage.isTemplate = false
        iconAttachment.image = iconImage

        attributedString.append(NSAttributedString(attachment: iconAttachment))
        attributedString.append(NSAttributedString(string: " \(text)"))

        button.attributedTitle = attributedString
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            if let button = statusItem.button {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)

                // Refresh data when popover opens
                Task {
                    await UsageManager.shared.refresh()
                }
            }
        }
    }
}
