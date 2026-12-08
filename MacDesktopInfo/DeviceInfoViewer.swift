import Foundation
import AppKit
import IOKit
import SystemConfiguration

struct NetworkDetails {
    var privateIP: String?
    var subnetMask: String?
    var router: String?
    var dns: String?
    var macAddress: String?
    var vpnIP: String?
}

class DeviceInfoViewer {

    // MARK: - Static information (read once at launch)

    static let serialNumber: String = getSerialNumber()
    static let cpuName: String = getCPUName() ?? "Unknown"
    static let ramSize: String = getRAMSize()
    static let osVersion: String = getOSVersion()

    // Public IP is cached; refreshed only on network change
    private static var cachedPublicIP: String = "Unknown"

    private static func runCommand(_ cmd: String, _ args: [String] = []) -> String {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: cmd)
        task.arguments = args
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice

        do {
            try task.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            task.waitUntilExit()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        } catch {
            return ""
        }
    }

    // MARK: - User Information

    static func getCurrentUser() -> String {
        return NSUserName()
    }

    static func getComputerName() -> String {
        return (SCDynamicStoreCopyComputerName(nil, nil) as String?) ?? "Unknown"
    }

    // ProcessInfo.hostName may block on reverse DNS; gethostname returns immediately
    static func getHostName() -> String {
        var buffer = [CChar](repeating: 0, count: 256)
        guard gethostname(&buffer, buffer.count) == 0 else { return "Unknown" }
        let name = String(cString: buffer)
        return name.isEmpty ? "Unknown" : name
    }

    // MARK: - Computer Information

    static func getRAMSize() -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = .useGB
        formatter.countStyle = .memory
        return formatter.string(fromByteCount: Int64(ProcessInfo.processInfo.physicalMemory))
    }

    static func getCPUName() -> String? {
        var size: Int = 0
        sysctlbyname("machdep.cpu.brand_string", nil, &size, nil, 0)
        var cpuName = [CChar](repeating: 0, count: size)
        sysctlbyname("machdep.cpu.brand_string", &cpuName, &size, nil, 0)
        return String(cString: cpuName)
    }

    static func getSerialNumber() -> String {
        let service = IOServiceGetMatchingService(kIOMainPortDefault,
                                                  IOServiceMatching("IOPlatformExpertDevice"))
        defer { IOObjectRelease(service) }

        if let serial = IORegistryEntryCreateCFProperty(service,
                                                        "IOPlatformSerialNumber" as CFString,
                                                        kCFAllocatorDefault,
                                                        0)?.takeRetainedValue() as? String {
            return serial
        }
        return "Unknown"
    }

    // Parse sw_vers output by key instead of line index; append RSR (ProductVersionExtra) if present
    static func getOSVersion() -> String {
        var values: [String: String] = [:]
        for line in runCommand("/usr/bin/sw_vers").components(separatedBy: .newlines) {
            let parts = line.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
            if parts.count == 2 { values[parts[0]] = parts[1] }
        }

        guard let version = values["ProductVersion"] else { return "Unknown" }
        let extra = values["ProductVersionExtra"].map { " \($0)" } ?? ""
        let build = values["BuildVersion"].map { " (\($0))" } ?? ""
        return version + extra + build
    }

    static func getLastRebootTime() -> String {
        var boottime = timeval()
        var size = MemoryLayout<timeval>.stride
        var mib: [Int32] = [CTL_KERN, KERN_BOOTTIME]

        if sysctl(&mib, 2, &boottime, &size, nil, 0) != -1 {
            let bootDate = Date(timeIntervalSince1970: Double(boottime.tv_sec))
            let components = Calendar.current.dateComponents([.day, .hour, .minute], from: bootDate, to: Date())

            if let days = components.day, let hours = components.hour, let minutes = components.minute {
                if days > 0 {
                    return "\(days)d \(hours)h \(minutes)m"
                } else if hours > 0 {
                    return "\(hours)h \(minutes)m"
                } else {
                    return "\(minutes)m"
                }
            }
        }
        return "Unknown"
    }

    // Same value as Finder (available includes purgeable); independent of the volume name
    static func getDiskSpace() -> (available: String, used: String)? {
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey]
        guard let values = try? URL(fileURLWithPath: "/").resourceValues(forKeys: keys),
              let total = values.volumeTotalCapacity,
              let available = values.volumeAvailableCapacityForImportantUsage else {
            return nil
        }
        return (available: formatGB(available), used: formatGB(Int64(total) - available))
    }

    private static func formatGB(_ bytes: Int64) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        formatter.decimalSeparator = ","
        formatter.groupingSeparator = "."
        return (formatter.string(from: NSNumber(value: Double(bytes) / 1_000_000_000)) ?? "0") + " GB"
    }

    // MARK: - Network Information

    // Physical interface (en*) details + VPN tunnel IP if present. No process spawn.
    static func getNetworkDetails() -> NetworkDetails {
        var details = NetworkDetails()
        guard let store = SCDynamicStoreCreate(nil, "MacDesktopInfo" as CFString, nil, nil) else { return details }

        func value(_ key: String) -> [String: Any]? {
            return SCDynamicStoreCopyValue(store, key as CFString) as? [String: Any]
        }

        // System Settings > Network service order
        let order = value("Setup:/Network/Global/IPv4")?["ServiceOrder"] as? [String] ?? []

        // Active IPv4 services: State:/Network/Service/<id>/IPv4
        let pattern = "State:/Network/Service/[^/]+/IPv4" as CFString
        let states = SCDynamicStoreCopyMultiple(store, nil, [pattern] as CFArray) as? [String: [String: Any]] ?? [:]

        let services: [(id: String, ipv4: [String: Any])] = states
            .map { (id: $0.key.components(separatedBy: "/")[3], ipv4: $0.value) }
            .sorted { (order.firstIndex(of: $0.id) ?? Int.max) < (order.firstIndex(of: $1.id) ?? Int.max) }

        func interfaceName(_ ipv4: [String: Any]) -> String {
            return ipv4["InterfaceName"] as? String ?? ""
        }

        // Physical: first active en* in service order (Wi-Fi, Ethernet, USB/TB adapter)
        if let physical = services.first(where: { interfaceName($0.ipv4).hasPrefix("en") }) {
            details.privateIP = (physical.ipv4["Addresses"] as? [String])?.first
            details.subnetMask = (physical.ipv4["SubnetMasks"] as? [String])?.first
            details.router = physical.ipv4["Router"] as? String

            let dnsKeys = ["State:/Network/Service/\(physical.id)/DNS",
                           "Setup:/Network/Service/\(physical.id)/DNS",
                           "State:/Network/Global/DNS"]
            details.dns = dnsKeys.lazy
                .compactMap { (value($0)?["ServerAddresses"] as? [String])?.first }
                .first

            details.macAddress = getHardwareMAC(for: interfaceName(physical.ipv4))
        }

        // VPN: tunnel interfaces; the global primary one wins (full tunnel)
        let primary = value("State:/Network/Global/IPv4")?["PrimaryInterface"] as? String
        let tunnels = services.filter { service in
            ["utun", "ipsec", "ppp"].contains { interfaceName(service.ipv4).hasPrefix($0) }
        }
        let vpn = tunnels.first(where: { interfaceName($0.ipv4) == primary }) ?? tunnels.first
        details.vpnIP = (vpn?.ipv4["Addresses"] as? [String])?.first

        return details
    }

    // Hardware (burned-in) MAC; not affected by Wi-Fi private address
    static func getHardwareMAC(for bsdName: String) -> String? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault,
                                                  IOBSDNameMatching(kIOMainPortDefault, 0, bsdName))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        guard let data = IORegistryEntrySearchCFProperty(service,
                                                         kIOServicePlane,
                                                         "IOMACAddress" as CFString,
                                                         kCFAllocatorDefault,
                                                         IOOptionBits(kIORegistryIterateRecursively | kIORegistryIterateParents)) as? Data else {
            return nil
        }
        return data.map { String(format: "%02x", $0) }.joined(separator: ":")
    }

    static func getPublicIP() -> String {
        let ip = runCommand("/usr/bin/curl", ["--silent", "--max-time", "3", "https://api.ipify.org"])
        // Don't show proxy / captive portal HTML responses
        return ip.range(of: #"^[0-9a-fA-F:.]+$"#, options: .regularExpression) != nil ? ip : "Unknown"
    }

    // MARK: - Render

    static func getSystemInfo(settings: DesktopInfoSettings = .default,
                              textColor: NSColor = .white,
                              refreshPublicIP: Bool = true) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.tabStops = [NSTextTab(textAlignment: .left, location: 120, options: [:])]
        paragraph.lineSpacing = 2
        paragraph.lineBreakMode = .byWordWrapping

        let headerAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: 12),
            .paragraphStyle: paragraph,
            .foregroundColor: textColor
        ]
        let textAttributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11),
            .paragraphStyle: paragraph,
            .foregroundColor: textColor
        ]
        let customTextAttributes: [NSAttributedString.Key: Any] = [
            .font: settings.customTextStyle == .bold ? NSFont.boldSystemFont(ofSize: 11) : NSFont.systemFont(ofSize: 11),
            .paragraphStyle: paragraph,
            .foregroundColor: textColor
        ]

        typealias Row = (label: String, value: String)
        var sections: [(title: String, showTitle: Bool, rows: [Row])] = []

        // User Information
        var userRows: [Row] = []
        if settings.showCurrentUser { userRows.append(("Current User", getCurrentUser())) }
        if settings.showComputerName { userRows.append(("Computer Name", getComputerName())) }
        if settings.showHostName { userRows.append(("Host Name", getHostName())) }
        sections.append(("User Information", settings.showUserSectionTitle, userRows))

        // Computer Information
        var computerRows: [Row] = []
        if settings.showChip { computerRows.append(("Chip", cpuName)) }
        if settings.showMemory { computerRows.append(("Memory", ramSize)) }
        if settings.showMacOS { computerRows.append(("macOS", osVersion)) }
        if settings.showSerialNumber { computerRows.append(("Serial Number", serialNumber)) }
        if settings.showLastReboot { computerRows.append(("Last Reboot", getLastRebootTime())) }
        if settings.showStorageAvailable || settings.showStorageUsed {
            let disk = getDiskSpace()
            if settings.showStorageAvailable { computerRows.append(("Storage Available", disk?.available ?? "Unknown")) }
            if settings.showStorageUsed { computerRows.append(("Storage Used", disk?.used ?? "Unknown")) }
        }
        sections.append(("Computer Information", settings.showComputerSectionTitle, computerRows))

        // Network Information
        var networkRows: [Row] = []
        let showAnyNetworkInfo = settings.showPrivateIP || settings.showVPNIP || settings.showPublicIP ||
                                 settings.showSubnetMask || settings.showRouter || settings.showDNSServer ||
                                 settings.showMACAddress
        if showAnyNetworkInfo {
            let network = getNetworkDetails()
            if settings.showPrivateIP { networkRows.append(("Private IP", network.privateIP ?? "Unknown")) }
            if settings.showVPNIP, let vpnIP = network.vpnIP { networkRows.append(("VPN IP", vpnIP)) }
            if settings.showPublicIP {
                // Retry every refresh until a public IP has been fetched once (e.g. offline or no profile at launch)
                if refreshPublicIP || cachedPublicIP == "Unknown" { cachedPublicIP = getPublicIP() }
                networkRows.append(("Public IP", cachedPublicIP))
            }
            if settings.showSubnetMask { networkRows.append(("Subnet Mask", network.subnetMask ?? "Unknown")) }
            if settings.showRouter { networkRows.append(("Router", network.router ?? "Unknown")) }
            if settings.showDNSServer { networkRows.append(("DNS Server", network.dns ?? "Unknown")) }
            if settings.showMACAddress { networkRows.append(("MAC Address", network.macAddress ?? "Unknown")) }
        }
        sections.append(("Network Information", settings.showNetworkSectionTitle, networkRows))

        // Join sections; no blank line between sections when all titles are hidden
        let allSectionTitlesHidden = !settings.showUserSectionTitle && !settings.showComputerSectionTitle && !settings.showNetworkSectionTitle
        let sectionSeparator = allSectionTitlesHidden ? "\n" : "\n\n"

        let body = NSMutableAttributedString()
        for section in sections where !section.rows.isEmpty {
            if body.length > 0 {
                body.append(NSAttributedString(string: sectionSeparator, attributes: textAttributes))
            }
            if section.showTitle {
                body.append(NSAttributedString(string: section.title + "\n", attributes: headerAttributes))
            }
            let lines = section.rows.map { "\($0.label):\t\($0.value)" }.joined(separator: "\n")
            body.append(NSAttributedString(string: lines, attributes: textAttributes))
        }

        // Custom Text (Top / Bottom)
        let customText = settings.showCustomText ? settings.customText.trimmingCharacters(in: .whitespacesAndNewlines) : ""
        guard !customText.isEmpty else { return body }

        let custom = NSAttributedString(string: wrap(customText, lineLength: 50), attributes: customTextAttributes)
        let gap = NSAttributedString(string: body.length > 0 ? "\n\n" : "", attributes: textAttributes)
        let result = NSMutableAttributedString()

        if settings.customTextPosition == .top {
            result.append(custom)
            result.append(gap)
            result.append(body)
        } else {
            result.append(body)
            result.append(gap)
            result.append(custom)
        }
        return result
    }

    // Word-based line wrapping; existing line breaks in the text are preserved
    private static func wrap(_ text: String, lineLength: Int) -> String {
        return text.components(separatedBy: .newlines).map { paragraph -> String in
            var lines: [String] = []
            var line = ""
            for word in paragraph.split(separator: " ") {
                if !line.isEmpty && line.count + word.count + 1 > lineLength {
                    lines.append(line)
                    line = String(word)
                } else {
                    line += line.isEmpty ? String(word) : " " + String(word)
                }
            }
            lines.append(line)
            return lines.joined(separator: "\n")
        }.joined(separator: "\n")
    }
}
