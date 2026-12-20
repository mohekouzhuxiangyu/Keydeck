import AppKit
import SwiftUI
import QuartzCore
import Combine

final class SidebarPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class KeyboardHUDPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

final class PanelController: NSObject, NSWindowDelegate {
    static let panelWidth: CGFloat = 552
    static let hudSize = NSSize(width: KeyboardHUDView.width, height: KeyboardHUDView.height)

    private let store: AppStore
    private let panel: SidebarPanel
    private let hudModel = KeyboardHUDModel()
    private let hudPanel: KeyboardHUDPanel
    private var isShown = false
    private var eventMonitor: Any?
    private var previousApp: NSRunningApplication?
    private var workspaceObserver: NSObjectProtocol?
    private var hideObserver: NSObjectProtocol?
    private var hoverCancellable: AnyCancellable?
    private var hudGeneration = 0

    init(store: AppStore) {
        self.store = store
        self.panel = SidebarPanel(
            contentRect: NSRect(x: 0, y: 0, width: Self.panelWidth, height: 820),
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        self.hudPanel = KeyboardHUDPanel(
            contentRect: NSRect(origin: .zero, size: Self.hudSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        super.init()
        configurePanel()
        configureHUD()
        setupObservers()
        setupHoverObserver()
    }

    deinit {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
        }
        if let workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(workspaceObserver)
        }
        if let hideObserver {
            NotificationCenter.default.removeObserver(hideObserver)
        }
    }

    private func configurePanel() {
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = false
        panel.acceptsMouseMovedEvents = true
        panel.isRestorable = false
        panel.tabbingMode = .disallowed
        panel.appearance = NSAppearance(named: .darkAqua)
        panel.delegate = self

        let container = PanelContainerView(frame: NSRect(x: 0, y: 0, width: Self.panelWidth, height: 820))
        container.wantsLayer = true
        container.layer?.cornerRadius = 26
        container.layer?.cornerCurve = .continuous
        container.layer?.masksToBounds = true
        container.layer?.backgroundColor = NSColor(calibratedRed: 0.05, green: 0.07, blue: 0.10, alpha: 1).cgColor
        container.autoresizingMask = [.width, .height]

        let hostingView = NSHostingView(rootView: ContentView().environmentObject(store))
        hostingView.frame = container.bounds
        hostingView.autoresizingMask = [.width, .height]
        container.addSubview(hostingView)
        panel.contentView = container
    }

    private func configureHUD() {
        hudPanel.isOpaque = false
        hudPanel.backgroundColor = .clear
        hudPanel.hasShadow = true
        hudPanel.level = .floating
        hudPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        hudPanel.hidesOnDeactivate = false
        hudPanel.isReleasedWhenClosed = false
        hudPanel.animationBehavior = .none
        hudPanel.ignoresMouseEvents = true
        hudPanel.isRestorable = false
        hudPanel.tabbingMode = .disallowed
        hudPanel.appearance = NSAppearance(named: .darkAqua)

        let container = PanelContainerView(frame: NSRect(origin: .zero, size: Self.hudSize))
        container.wantsLayer = true
        container.layer?.cornerRadius = 22
        container.layer?.cornerCurve = .continuous
        container.layer?.masksToBounds = true
        container.layer?.backgroundColor = NSColor(calibratedRed: 0.05, green: 0.07, blue: 0.10, alpha: 1).cgColor
        container.autoresizingMask = [.width, .height]

        let hostingView = NSHostingView(rootView: KeyboardHUDView(model: hudModel))
        hostingView.frame = container.bounds
        hostingView.autoresizingMask = [.width, .height]
        container.addSubview(hostingView)
        hudPanel.contentView = container
    }

    private func setupHoverObserver() {
        hoverCancellable = store.$hoveredShortcutID
            .removeDuplicates()
            .sink { [weak self] id in
                self?.handleHoverChange(id)
            }
    }

    private func handleHoverChange(_ id: String?) {
        guard let id, isShown, let shortcut = store.shortcut(withID: id) else {
            hideHUD()
            return
        }
        hudModel.shortcut = shortcut
        showHUD()
    }

    private func hudFrame(for panelFrame: NSRect, visibleFrame: NSRect) -> NSRect {
        let gap: CGFloat = 14
        let x = max(visibleFrame.minX + 8, panelFrame.minX - Self.hudSize.width - gap)
        let y = panelFrame.minY + 24
        return NSRect(x: x, y: y, width: Self.hudSize.width, height: Self.hudSize.height)
    }

    private func showHUD() {
        guard isShown, let screen = panel.screen ?? targetScreen() else { return }
        let targetPanelFrame = shownFrame(for: screen)
        let frame = hudFrame(for: targetPanelFrame, visibleFrame: screen.visibleFrame)
        hudGeneration += 1

        let wasVisible = hudPanel.isVisible
        hudPanel.setFrame(frame, display: false)
        if !wasVisible {
            hudPanel.alphaValue = 0
            panel.addChildWindow(hudPanel, ordered: .above)
            hudPanel.orderFront(nil)
        }

        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.18
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            hudPanel.animator().alphaValue = 1
        }
    }

    private func hideHUD() {
        hudGeneration += 1
        guard hudPanel.isVisible else { return }
        let generation = hudGeneration
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.15
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            hudPanel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self, self.hudGeneration == generation else { return }
            self.panel.removeChildWindow(self.hudPanel)
            self.hudPanel.orderOut(nil)
            self.hudPanel.alphaValue = 1
        })
    }

    private func setupObservers() {
        if let front = NSWorkspace.shared.frontmostApplication,
           front.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            previousApp = front
        }

        workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            if app.processIdentifier != ProcessInfo.processInfo.processIdentifier {
                self?.previousApp = app
            }
        }

        hideObserver = NotificationCenter.default.addObserver(
            forName: .keydeckHidePanel,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.hide()
        }
    }

    private func targetScreen() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        if let screen = NSScreen.screens.first(where: { NSPointInRect(mouse, $0.frame) }) {
            return screen
        }
        return NSScreen.main ?? NSScreen.screens.first
    }

    private func shownFrame(for screen: NSScreen) -> NSRect {
        let visible = screen.visibleFrame
        let height = min(920, max(560, visible.height - 28))
        let x = visible.maxX - Self.panelWidth - 12
        let y = visible.minY + (visible.height - height) / 2
        return NSRect(x: x, y: y, width: Self.panelWidth, height: height)
    }

    private func hiddenFrame(for screen: NSScreen, y: CGFloat, height: CGFloat) -> NSRect {
        NSRect(
            x: screen.frame.maxX + 28,
            y: y,
            width: Self.panelWidth,
            height: height
        )
    }

    func toggle() {
        if isShown {
            hide()
        } else {
            show()
        }
    }

    func show() {
        guard !isShown else {
            panel.makeKeyAndOrderFront(nil)
            store.requestSearchFocus()
            return
        }

        isShown = true
        guard let screen = targetScreen() else { return }

        let shown = shownFrame(for: screen)
        let hidden = hiddenFrame(for: screen, y: shown.minY, height: shown.height)

        store.prepareForPresentation()

        panel.setFrame(hidden, display: false)
        panel.alphaValue = 0
        panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        installEventMonitor()

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.30
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().setFrame(shown, display: true)
            panel.animator().alphaValue = 1
        }, completionHandler: { [weak self] in
            guard let self, self.isShown else { return }
            self.panel.makeKeyAndOrderFront(nil)
            self.store.requestSearchFocus()
        })

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
            guard let self, self.isShown else { return }
            self.panel.makeKey()
            self.store.requestSearchFocus()
        }
    }

    func hide() {
        guard isShown else { return }
        isShown = false
        store.clearHover()
        removeEventMonitor()

        guard let screen = panel.screen ?? targetScreen() else {
            panel.orderOut(nil)
            return
        }

        let target = hiddenFrame(for: screen, y: panel.frame.minY, height: panel.frame.height)
        let appToRestore = previousApp

        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.22
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().setFrame(target, display: true)
            panel.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self, !self.isShown else { return }
            self.panel.orderOut(nil)
            self.panel.alphaValue = 1
            if let appToRestore,
               !appToRestore.isTerminated,
               appToRestore.processIdentifier != ProcessInfo.processInfo.processIdentifier {
                appToRestore.activate(options: [])
            }
        })
    }

    private func installEventMonitor() {
        removeEventMonitor()
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.panel.isKeyWindow else { return event }

            if event.keyCode == 53 {
                self.hide()
                return nil
            }

            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            if flags.contains(.command), let chars = event.charactersIgnoringModifiers?.lowercased() {
                if chars == "f" {
                    self.store.requestSearchFocus()
                    return nil
                }
                if chars == "w" {
                    self.hide()
                    return nil
                }
                if chars == "q" {
                    NSApp.terminate(nil)
                    return nil
                }
            }

            return event
        }
    }

    private func removeEventMonitor() {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        guard isShown, !store.isPinned else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
            guard let self, self.isShown, !self.store.isPinned, !self.panel.isKeyWindow else { return }
            self.hide()
        }
    }
}

final class PanelContainerView: NSView {
    override var isOpaque: Bool { false }
}
