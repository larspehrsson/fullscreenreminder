import AppKit
import SwiftUI

final class SettingsWindowController: NSWindowController {
    init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 640, height: 460),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Settings"
        window.isReleasedWhenClosed = false
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private var resignObserver: NSObjectProtocol?
    /// The window's size and place are kept under this name between openings and launches.
    private static let frameName = "SettingsWindow"

    func present(with viewModel: CalendarSelectionViewModel) {
        guard let window else { return }
        viewModel.reload()

        // The user can resize the window; the content only sets its smallest size. Letting the
        // hosting controller set the size through .intrinsicContentSize constraints collapsed the
        // window to 0x0 on a second opening.
        let previousFrame = window.isVisible || window.frameAutosaveName == Self.frameName ? window.frame : nil
        let hostingController = NSHostingController(rootView: SettingsView(calendarSelectionViewModel: viewModel))
        hostingController.sizingOptions = [.minSize]
        window.contentViewController = hostingController
        if let previousFrame {
            // Setting the content resizes the window to the content's ideal size: put it back.
            window.setFrame(previousFrame, display: false)
        } else if !window.setFrameUsingName(Self.frameName) {
            fit(to: hostingController.view.fittingSize)
            window.center()
        }
        window.setFrameAutosaveName(Self.frameName)

        // Close when the user switches to another app. Otherwise the window lingers behind other
        // windows (or on another Space), and clicking the menu bar icon, which activates the app,
        // brings it back as if Settings had opened by itself.
        if resignObserver == nil {
            resignObserver = NotificationCenter.default.addObserver(
                forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
            ) { [weak self] _ in
                self?.close()
            }
        }

        showWindow(nil)
        // A menu bar (LSUIElement) app is usually not active when this is called, and macOS
        // no longer lets it force itself frontmost, so bring the window forward regardless.
        window.orderFrontRegardless()
        window.makeKey()
        NSApp.activate()
    }

    /// The first time: the content's ideal size, no taller than the screen.
    private func fit(to size: NSSize) {
        guard let window, size.width > 100, size.height > 100 else { return }
        let visible = (window.screen ?? NSScreen.main)?.visibleFrame
        let contentSize = NSSize(width: size.width, height: min(size.height, (visible?.height ?? 900) - 40))
        window.setContentSize(contentSize)
    }
}
