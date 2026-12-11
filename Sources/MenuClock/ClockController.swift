import AppKit
import ServiceManagement

/// Owns the status item: shows the time in the chosen zone and the menu that chooses it.
@MainActor
final class ClockController: NSObject {
    private static let zoneDefaultsKey = "timeZoneIdentifier"

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let formatter = DateFormatter()
    private var timer: Timer?

    /// nil means the system time zone.
    private var zoneIdentifier: String? {
        didSet {
            UserDefaults.standard.set(zoneIdentifier, forKey: Self.zoneDefaultsKey)
            applyZone()
        }
    }

    override init() {
        zoneIdentifier = UserDefaults.standard.string(forKey: Self.zoneDefaultsKey)
        super.init()
        // Follows the system menu bar clock ("Wed Dec 9 14:30") and adds the zone
        // ("PST"). A localized template would add a comma or "at", so only the
        // time part is localized: "j" picks 12- or 24-hour from the user's settings.
        let time = DateFormatter.dateFormat(fromTemplate: "jmm", options: 0, locale: .current) ?? "HH:mm"
        formatter.dateFormat = "EEE MMM d \(time) zzz"
        statusItem.button?.font = .monospacedDigitSystemFont(ofSize: 0, weight: .regular)
        applyZone()
        observeClockChanges()
    }

    private var zone: TimeZone {
        zoneIdentifier.flatMap(TimeZone.init(identifier:)) ?? .autoupdatingCurrent
    }

    private func applyZone() {
        formatter.timeZone = zone
        statusItem.menu = buildMenu()
        tick()
    }

    /// Renders now, then schedules the next render for the start of the next minute.
    /// A one-shot timer per minute does not drift, and a timer that came due
    /// during sleep fires on wake.
    private func tick() {
        let now = Date()
        statusItem.button?.title = formatter.string(from: now)

        timer?.invalidate()
        let seconds = Calendar.current.component(.second, from: now)
        let nextMinute = now.addingTimeInterval(TimeInterval(60 - seconds))
        let start = Calendar.current.date(bySetting: .nanosecond, value: 0, of: nextMinute) ?? nextMinute
        let timer = Timer(fire: start, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func observeClockChanges() {
        let names: [Notification.Name] = [.NSSystemClockDidChange, .NSSystemTimeZoneDidChange]
        for name in names {
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.applyZone() }
            }
        }
    }

    // MARK: - Menu

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        let system = item("System Time Zone (\(TimeZone.current.identifier))", zone: nil)
        menu.addItem(system)
        // Not "UTC": Foundation turns that identifier into "GMT", and the title would read GMT.
        menu.addItem(item("UTC", zone: "Etc/UTC"))
        menu.addItem(.separator())

        for (region, identifiers) in zonesByRegion() {
            let regionItem = NSMenuItem(title: region, action: nil, keyEquivalent: "")
            let submenu = NSMenu()
            for identifier in identifiers {
                submenu.addItem(item(cityName(identifier, in: region), zone: identifier))
            }
            if identifiers.contains(where: { $0 == zoneIdentifier }) {
                regionItem.state = .on
            }
            regionItem.submenu = submenu
            menu.addItem(regionItem)
        }

        menu.addItem(.separator())
        let login = NSMenuItem(title: "Open at Login", action: #selector(toggleOpenAtLogin(_:)), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(NSMenuItem(title: "Quit Menu Clock", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        return menu
    }

    private func item(_ title: String, zone identifier: String?) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: #selector(selectZone(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = identifier
        item.state = identifier == zoneIdentifier ? .on : .off
        return item
    }

    @objc private func selectZone(_ sender: NSMenuItem) {
        zoneIdentifier = sender.representedObject as? String
    }

    /// Registers the bundle that runs now, so move the app to /Applications first:
    /// macOS records the app's path, and a later move or rebuild elsewhere breaks the item.
    /// Under `swift run` there is no bundle, and the call fails.
    @objc private func toggleOpenAtLogin(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSAlert(error: error).runModal()
        }
        statusItem.menu = buildMenu()
    }

    /// Groups "Europe/Paris" under "Europe". Identifiers without a region
    /// ("GMT") are left out: UTC has its own item.
    private func zonesByRegion() -> [(String, [String])] {
        let grouped = Dictionary(grouping: TimeZone.knownTimeZoneIdentifiers.filter { $0.contains("/") }) {
            String($0.prefix { $0 != "/" })
        }
        return grouped.keys.sorted().map { ($0, grouped[$0]!.sorted()) }
    }

    /// "America/Argentina/Buenos_Aires" in "America" -> "Argentina / Buenos Aires"
    private func cityName(_ identifier: String, in region: String) -> String {
        identifier.dropFirst(region.count + 1)
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "/", with: " / ")
    }
}
