import AppKit

struct DesktopInfoPosition {
    // visibleFrame: screen area excluding the menu bar and Dock
    static func calculatePosition(for position: String, windowSize: NSSize, on screen: NSScreen) -> NSPoint {
        let frame = screen.visibleFrame
        let padding: CGFloat = 20

        let left = frame.minX + padding
        let right = frame.maxX - windowSize.width - padding
        let bottom = frame.minY + padding
        let top = frame.maxY - windowSize.height - padding

        switch position {
        case "UpperLeft":  return NSPoint(x: left, y: top)
        case "UpperRight": return NSPoint(x: right, y: top)
        case "LowerRight": return NSPoint(x: right, y: bottom)
        default:           return NSPoint(x: left, y: bottom) // LowerLeft (default)
        }
    }
}
