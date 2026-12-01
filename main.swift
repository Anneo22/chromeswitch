// One hotkey for Chrome: brings Chrome to the front, or, when it already is,
// switches to its other window (full-screen windows included).
import Cocoa
import Carbon.HIToolbox

let browser = "com.google.Chrome"
let key = kVK_ANSI_C, modifiers = optionKey  // Option+C

let swapWindows = NSAppleScript(source: """
    tell application id "\(browser)"
        if (count of windows) > 1 then set index of window 2 to 1
        activate
    end tell
    """)!

func onHotKey() {
    if NSWorkspace.shared.frontmostApplication?.bundleIdentifier == browser {
        var error: NSDictionary?
        swapWindows.executeAndReturnError(&error)
        if let error { NSLog("swap failed: \(error)") }
    } else if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: browser) {
        NSWorkspace.shared.openApplication(at: url, configuration: .init())  // launches or activates
    }
}

var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
    DispatchQueue.main.async(execute: onHotKey)
    return noErr
}, 1, &pressed, nil, nil)

var hotKey: EventHotKeyRef?
guard RegisterEventHotKey(UInt32(key), UInt32(modifiers), EventHotKeyID(signature: 0, id: 1),
                          GetApplicationEventTarget(), 0, &hotKey) == noErr else {
    print("ChromeSwitch: could not register the hotkey"); exit(1)
}

NSApplication.shared.setActivationPolicy(.accessory)
NSApplication.shared.run()
