import Foundation

enum CustomTextPosition: String {
    case top = "Top"
    case bottom = "Bottom"
}

enum CustomTextStyle: String {
    case regular = "Regular"
    case bold = "Bold"
}

struct DesktopInfoSettings {
    // Window Settings
    var windowPosition: String = "LowerLeft"
    var windowBackground: Bool = true
    var windowAppearance: String = "Auto"   // Auto | Dark | Light
    
    // Custom Text Settings
    var showCustomText: Bool = false
    var customText: String = ""
    var customTextPosition: CustomTextPosition = .top
    var customTextStyle: CustomTextStyle = .regular
    
    // User Information
    var showUserSectionTitle: Bool = true
    var showCurrentUser: Bool = true
    var showComputerName: Bool = true
    var showHostName: Bool = true
    
    // Computer Information
    var showComputerSectionTitle: Bool = true
    var showChip: Bool = true
    var showMemory: Bool = true
    var showMacOS: Bool = true
    var showSerialNumber: Bool = true
    var showLastReboot: Bool = true
    var showStorageAvailable: Bool = true
    var showStorageUsed: Bool = true
    
    // Network Information
    var showNetworkSectionTitle: Bool = true
    var showPrivateIP: Bool = true
    var showVPNIP: Bool = true
    var showPublicIP: Bool = true
    var showSubnetMask: Bool = true
    var showRouter: Bool = true
    var showDNSServer: Bool = true
    var showMACAddress: Bool = true
    
    static let `default` = DesktopInfoSettings()
    
    init() {}
    
    init(from preferences: [String: Any]) {
        // Window Settings - top level properties
        self.windowPosition = preferences["windowPosition"] as? String ?? "LowerLeft"
        self.windowBackground = preferences["windowBackground"] as? Bool ?? true

        // Legacy profiles: windowBackgroundColor Black/White -> Dark/Light
        if let appearance = preferences["windowAppearance"] as? String {
            self.windowAppearance = appearance
        } else if let legacyColor = preferences["windowBackgroundColor"] as? String {
            self.windowAppearance = legacyColor == "White" ? "Light" : "Dark"
        }
        
        // Custom Text Settings - nested properties
        if let customTextInfo = preferences["customText"] as? [String: Any] {
            self.showCustomText = customTextInfo["showCustomText"] as? Bool ?? false
            self.customText = customTextInfo["text"] as? String ?? ""
            if let positionStr = customTextInfo["position"] as? String,
               let position = CustomTextPosition(rawValue: positionStr) {
                self.customTextPosition = position
            }
            if let styleStr = customTextInfo["style"] as? String,
               let style = CustomTextStyle(rawValue: styleStr) {
                self.customTextStyle = style
            }
        } else {
            // Backward compatibility: also check the flat (legacy) keys
            self.showCustomText = preferences["showCustomText"] as? Bool ?? false
            self.customText = preferences["customText"] as? String ?? ""
            if let positionStr = preferences["customTextPosition"] as? String,
               let position = CustomTextPosition(rawValue: positionStr) {
                self.customTextPosition = position
            }
            if let styleStr = preferences["customTextStyle"] as? String,
               let style = CustomTextStyle(rawValue: styleStr) {
                self.customTextStyle = style
            }
        }
        
        // User Information - nested properties
        if let userInfo = preferences["userInformation"] as? [String: Any] {
            self.showUserSectionTitle = userInfo["showUserSectionTitle"] as? Bool ?? true
            self.showCurrentUser = userInfo["showCurrentUser"] as? Bool ?? true
            self.showComputerName = userInfo["showComputerName"] as? Bool ?? true
            self.showHostName = userInfo["showHostName"] as? Bool ?? true
        } else {
            // Backward compatibility: also check the flat (legacy) keys
        self.showUserSectionTitle = preferences["showUserSectionTitle"] as? Bool ?? true
        self.showCurrentUser = preferences["showCurrentUser"] as? Bool ?? true
        self.showComputerName = preferences["showComputerName"] as? Bool ?? true
        self.showHostName = preferences["showHostName"] as? Bool ?? true
        }
        
        // Computer Information - nested properties
        if let computerInfo = preferences["computerInformation"] as? [String: Any] {
            self.showComputerSectionTitle = computerInfo["showComputerSectionTitle"] as? Bool ?? true
            self.showChip = computerInfo["showChip"] as? Bool ?? true
            self.showMemory = computerInfo["showMemory"] as? Bool ?? true
            self.showMacOS = computerInfo["showMacOS"] as? Bool ?? true
            self.showSerialNumber = computerInfo["showSerialNumber"] as? Bool ?? true
            self.showLastReboot = computerInfo["showLastReboot"] as? Bool ?? true
            self.showStorageAvailable = computerInfo["showStorageAvailable"] as? Bool ?? true
            self.showStorageUsed = computerInfo["showStorageUsed"] as? Bool ?? true
        } else {
            // Backward compatibility: also check the flat (legacy) keys
        self.showComputerSectionTitle = preferences["showComputerSectionTitle"] as? Bool ?? true
        self.showChip = preferences["showChip"] as? Bool ?? true
        self.showMemory = preferences["showMemory"] as? Bool ?? true
        self.showMacOS = preferences["showMacOS"] as? Bool ?? true
        self.showSerialNumber = preferences["showSerialNumber"] as? Bool ?? true
        self.showLastReboot = preferences["showLastReboot"] as? Bool ?? true
        self.showStorageAvailable = preferences["showStorageAvailable"] as? Bool ?? true
        self.showStorageUsed = preferences["showStorageUsed"] as? Bool ?? true
        }
        
        // Network Information - nested properties
        if let networkInfo = preferences["networkInformation"] as? [String: Any] {
            self.showNetworkSectionTitle = networkInfo["showNetworkSectionTitle"] as? Bool ?? true
            self.showPrivateIP = networkInfo["showPrivateIP"] as? Bool ?? true
            self.showVPNIP = networkInfo["showVPNIP"] as? Bool ?? true
            self.showPublicIP = networkInfo["showPublicIP"] as? Bool ?? true
            self.showSubnetMask = networkInfo["showSubnetMask"] as? Bool ?? true
            self.showRouter = networkInfo["showRouter"] as? Bool ?? true
            self.showDNSServer = networkInfo["showDNSServer"] as? Bool ?? true
            self.showMACAddress = networkInfo["showMACAddress"] as? Bool ?? true
        } else {
            // Backward compatibility: also check the flat (legacy) keys
        self.showNetworkSectionTitle = preferences["showNetworkSectionTitle"] as? Bool ?? true
        self.showPrivateIP = preferences["showPrivateIP"] as? Bool ?? true
        self.showVPNIP = preferences["showVPNIP"] as? Bool ?? true
        self.showPublicIP = preferences["showPublicIP"] as? Bool ?? true
        self.showSubnetMask = preferences["showSubnetMask"] as? Bool ?? true
        self.showRouter = preferences["showRouter"] as? Bool ?? true
        self.showDNSServer = preferences["showDNSServer"] as? Bool ?? true
        self.showMACAddress = preferences["showMACAddress"] as? Bool ?? true
        }
    }
} 