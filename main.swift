// One hotkey for Chrome: brings Chrome to the front, or, when it already is,
// switches to its other window (full-screen windows included).
import Cocoa
import Carbon.HIToolbox

let browser = "com.google.Chrome"
let key = kVK_ANSI_C, modifiers = optionKey  // Option+C

// "set index of window 2 to 1", sent to one Chrome process. Targeting the process,
// not the bundle id, keeps the event on the Chrome you are looking at when a test
// runner (Playwright, Selenium) has started a second copy of Chrome.
func code(_ s: String) -> FourCharCode { s.utf8.reduce(0) { $0 << 8 | FourCharCode($1) } }

func specifier(_ want: String, _ form: String, _ data: NSAppleEventDescriptor,
               in container: NSAppleEventDescriptor) -> NSAppleEventDescriptor {
    let spec = NSAppleEventDescriptor.record().coerce(toDescriptorType: code("obj "))!
    spec.setDescriptor(NSAppleEventDescriptor(typeCode: code(want)), forKeyword: code("want"))
    spec.setDescriptor(NSAppleEventDescriptor(enumCode: code(form)), forKeyword: code("form"))
    spec.setDescriptor(data, forKeyword: code("seld"))
    spec.setDescriptor(container, forKeyword: code("from"))
    return spec
}

func bringSecondWindowForward(_ chrome: NSRunningApplication) {
    let window2 = specifier("cwin", "indx", NSAppleEventDescriptor(int32: 2), in: .null())
    let index = specifier("prop", "prop", NSAppleEventDescriptor(typeCode: code("pidx")), in: window2)
    let event = NSAppleEventDescriptor.appleEvent(
        withEventClass: code("core"), eventID: code("setd"),
        targetDescriptor: NSAppleEventDescriptor(processIdentifier: chrome.processIdentifier),
        returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
    event.setParam(index, forKeyword: code("----"))
    event.setParam(NSAppleEventDescriptor(int32: 1), forKeyword: code("data"))
    do { _ = try event.sendEvent(options: .waitForReply, timeout: 2) }
    catch { NSLog("ChromeSwitch: swap failed: \(error)") }  // expected with a single window
    chrome.activate()
}

// Your Chrome was started by macOS (parent pid 1). Copies started by test runners
// (Playwright, Selenium) are children of node or python, and can even take focus.
func startedByMacOS(_ app: NSRunningApplication) -> Bool {
    var info = kinfo_proc(), size = MemoryLayout<kinfo_proc>.stride
    var mib = [CTL_KERN, KERN_PROC, KERN_PROC_PID, app.processIdentifier]
    return sysctl(&mib, 4, &info, &size, nil, 0) == 0 && info.kp_eproc.e_ppid == 1
}

func onHotKey() {
    let copies = NSRunningApplication.runningApplications(withBundleIdentifier: browser)
    guard let chrome = copies.first(where: startedByMacOS) ?? copies.first else {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: browser) {
            NSWorkspace.shared.openApplication(at: url, configuration: .init())
        }
        return
    }
    if NSWorkspace.shared.frontmostApplication?.processIdentifier == chrome.processIdentifier {
        bringSecondWindowForward(chrome)
    } else {
        chrome.activate()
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

// Ask for Automation consent at startup, so the first press is not the one that waits.
DispatchQueue.global().async {
    let target = NSAppleEventDescriptor(bundleIdentifier: browser)
    let status = AEDeterminePermissionToAutomateTarget(target.aeDesc, typeWildCard, typeWildCard, true)
    FileHandle.standardError.write("ChromeSwitch: automation permission status \(status)\n".data(using: .utf8)!)
}

NSApplication.shared.setActivationPolicy(.accessory)
NSApplication.shared.run()
