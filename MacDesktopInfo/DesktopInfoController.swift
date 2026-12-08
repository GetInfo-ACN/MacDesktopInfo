import AppKit
import Network

class DesktopInfoController: NSObject {
    private(set) var window: NSWindow!
    private var infoLabel: NSTextField!
    private var backgroundView: NSView!
    private var dimView: NSView!
    private var networkMonitor: NWPathMonitor?
    private var pendingRefresh: DispatchWorkItem?
    private var prefsWatcher: DispatchSourceFileSystemObject?

    // Data collection runs serially off the main thread
    private let workQueue = DispatchQueue(label: "com.GetInfo.MacDesktopInfo.update")
    private let managedPrefsPath = "/Library/Managed Preferences/com.GetInfo.MacDesktopInfo.plist"

    override init() {
        super.init()
        setupWindow()
        setupNotifications()
        setupTimers()
        setupNetworkMonitoring()
        setupManagedPrefsWatcher()
        updateInfo(refreshPublicIP: true)
    }

    private func loadSettings() -> DesktopInfoSettings? {
        guard let preferences = NSDictionary(contentsOfFile: managedPrefsPath) as? [String: Any] else { return nil }
        return DesktopInfoSettings(from: preferences)
    }

    // MARK: - Window

    private func setupWindow() {
        let window = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.ignoresMouseEvents = true
        window.isReleasedWhenClosed = false
        window.level = NSWindow.Level(Int(CGWindowLevelForKey(.desktopWindow)))
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]

        let contentView = NSView()
        window.contentView = contentView

        let background = Self.makeBackgroundView()
        contentView.addSubview(background)

        // Fixed 20% dim layer above the glass, below the text (Dark mode only)
        let dim = NSView()
        dim.wantsLayer = true
        dim.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.20).cgColor
        dim.layer?.cornerRadius = 20
        dim.layer?.cornerCurve = .continuous
        dim.isHidden = true
        contentView.addSubview(dim)

        let label = NSTextField(labelWithString: "")
        label.wantsLayer = true
        label.isSelectable = false
        label.maximumNumberOfLines = 0
        label.cell?.wraps = true
        label.lineBreakMode = .byWordWrapping
        contentView.addSubview(label)

        self.window = window
        self.infoLabel = label
        self.backgroundView = background
        self.dimView = dim
    }

    // Glass background: regular Liquid Glass on macOS 26+ (like Control Center), blurred visual effect on earlier versions
    private static func makeBackgroundView() -> NSView {
        let radius: CGFloat = 20

        if #available(macOS 26.0, *) {
            let glass = NSGlassEffectView()
            glass.cornerRadius = radius
            return glass
        }

        let effect = NSVisualEffectView()
        effect.material = .popover
        effect.blendingMode = .behindWindow
        effect.state = .active   // a desktop-level window is never active; keep the blur on
        effect.wantsLayer = true
        effect.layer?.cornerRadius = radius
        effect.layer?.cornerCurve = .continuous
        effect.layer?.masksToBounds = true
        return effect
    }

    // Position, size and colors are re-applied every time the profile is read
    private func apply(settings: DesktopInfoSettings?, text: NSAttributedString?) {
        guard let settings = settings, let text = text else {
            // No profile / profile removed: keep the process alive, hide the window
            window.orderOut(nil)
            return
        }

        infoLabel.attributedStringValue = text
        layoutWindow(settings: settings)
        window.orderFrontRegardless()
    }

    private func layoutWindow(settings: DesktopInfoSettings) {
        guard let screen = NSScreen.screens.first else { return }

        let padding = (screen.frame.height * 0.02).rounded()
        let maxTextSize = NSSize(width: screen.visibleFrame.width * 0.40 - padding * 2,
                                 height: screen.visibleFrame.height * 0.80)
        let fitSize = infoLabel.cell?.cellSize(forBounds: NSRect(origin: .zero, size: maxTextSize)) ?? .zero
        let textSize = NSSize(width: ceil(min(fitSize.width, maxTextSize.width)),
                              height: ceil(min(fitSize.height, maxTextSize.height)))
        let windowSize = NSSize(width: textSize.width + padding * 2, height: textSize.height + padding * 2)

        let origin = DesktopInfoPosition.calculatePosition(for: settings.windowPosition, windowSize: windowSize, on: screen)
        window.setFrame(NSRect(origin: origin, size: windowSize), display: true)
        infoLabel.frame = NSRect(origin: NSPoint(x: padding, y: padding), size: textSize)

        // Appearance: glass tone and text color follow it automatically
        let isDark = Self.isDark(settings)
        window.appearance = NSAppearance(named: isDark ? .darkAqua : .aqua)

        backgroundView.frame = window.contentView?.bounds ?? .zero
        backgroundView.isHidden = !settings.windowBackground

        // Dark: dim the glass to keep white text readable on bright wallpapers
        dimView.frame = backgroundView.frame
        dimView.isHidden = !(settings.windowBackground && isDark)
    }

    // Solid black / white text; resolved at draw time from the window appearance
    private static let textColor = NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? .white : .black
    }

    // Auto: follows the system Appearance (Light/Dark) setting
    private static func isDark(_ settings: DesktopInfoSettings) -> Bool {
        switch settings.windowAppearance {
        case "Dark":  return true
        case "Light": return false
        default:      return NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        }
    }

    // MARK: - Update

    private func updateInfo(refreshPublicIP: Bool) {
        workQueue.async { [weak self] in
            guard let self = self else { return }
            let settings = self.loadSettings()
            let text = settings.map {
                DeviceInfoViewer.getSystemInfo(settings: $0,
                                               textColor: Self.textColor,
                                               refreshPublicIP: refreshPublicIP)
            }
            DispatchQueue.main.async {
                self.apply(settings: settings, text: text)
            }
        }
    }

    @objc private func refreshAll() {
        updateInfo(refreshPublicIP: true)
    }

    @objc private func refreshLocal() {
        updateInfo(refreshPublicIP: false)
    }

    // MARK: - Triggers

    private func setupNotifications() {
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(refreshAll), name: NSWorkspace.didWakeNotification, object: nil)
        workspace.addObserver(self, selector: #selector(refreshLocal), name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)

        DistributedNotificationCenter.default().addObserver(self,
                                                            selector: #selector(refreshLocal),
                                                            name: NSNotification.Name("com.apple.screenIsUnlocked"),
                                                            object: nil)

        // System Light/Dark change (glass tone in Auto mode)
        DistributedNotificationCenter.default().addObserver(self,
                                                            selector: #selector(refreshLocal),
                                                            name: NSNotification.Name("AppleInterfaceThemeChangedNotification"),
                                                            object: nil)

        // Display connect/disconnect, resolution change
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(refreshLocal),
                                               name: NSApplication.didChangeScreenParametersNotification,
                                               object: nil)
    }

    private func setupTimers() {
        // Uptime, disk, profile changes: every minute (no process spawn)
        let minuteTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.updateInfo(refreshPublicIP: false)
        }
        minuteTimer.tolerance = 10   // allow wake-up coalescing (energy efficiency)
        // Public IP: every 3 hours (also refreshed on network change)
        let publicIPTimer = Timer.scheduledTimer(withTimeInterval: 3 * 60 * 60, repeats: true) { [weak self] _ in
            self?.updateInfo(refreshPublicIP: true)
        }
        publicIPTimer.tolerance = 60
    }

    private func setupNetworkMonitoring() {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] _ in
            DispatchQueue.main.async { self?.scheduleRefresh() }
        }
        monitor.start(queue: DispatchQueue.global(qos: .utility))
        networkMonitor = monitor
    }

    // Profile installed / changed / removed: refresh within 2 s instead of waiting for the minute timer
    private func setupManagedPrefsWatcher() {
        let fd = open("/Library/Managed Preferences", O_EVTONLY)
        guard fd >= 0 else { return }   // folder missing (no MDM): the minute timer still covers it

        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd,
                                                               eventMask: [.write, .rename, .delete],
                                                               queue: .main)
        source.setEventHandler { [weak self] in self?.scheduleRefresh() }
        source.setCancelHandler { close(fd) }
        source.resume()
        prefsWatcher = source
    }

    // Network and profile changes arrive in bursts; 2 s debounce, full refresh incl. public IP
    private func scheduleRefresh() {
        pendingRefresh?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.updateInfo(refreshPublicIP: true) }
        pendingRefresh = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
    }
}
