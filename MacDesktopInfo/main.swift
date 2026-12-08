//
//  main.swift
//  MacDesktopInfo
//
//  Created by Hüseyin Usta on 3.03.2025.
//

import AppKit

// Background process, hidden from the Dock and Cmd-Tab
let app = NSApplication.shared
app.setActivationPolicy(.accessory)

// The controller manages window visibility (hidden when there is no profile)
let controller = DesktopInfoController()

// NSApplication event loop: required for screen / sleep / workspace notifications
app.run()
