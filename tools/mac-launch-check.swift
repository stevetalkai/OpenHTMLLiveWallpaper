import AppKit

// Run only on a test Mac. Launch the exact bundle that came out of the public download.
guard CommandLine.arguments.count == 2,
      let bundle = Bundle(path: CommandLine.arguments[1]), let id = bundle.bundleIdentifier,
      let screen = NSScreen.main else {
    print("Expected a macOS application and an interactive GUI session.")
    exit(2)
}
guard NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty else {
    print("Quit the running app before the test.")
    exit(2)
}

func window(of pid: pid_t) -> CGRect? {
    let rows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                          kCGNullWindowID) as? [[String: Any]] ?? []
    for row in rows {
        guard row[kCGWindowOwnerPID as String] as? Int32 == pid,
              row[kCGWindowLayer as String] as? Int == 0,
              let box = row[kCGWindowBounds as String] as? NSDictionary,
              let frame = CGRect(dictionaryRepresentation: box),
              frame.width > 250, frame.height > 220 else { continue }
        return frame
    }
    return nil
}

func check() throws -> Bool {
    let app = Process()
    app.executableURL = bundle.executableURL
    try app.run()
    defer {
        if app.isRunning { app.terminate() }
        for _ in 0..<30 where app.isRunning { Thread.sleep(forTimeInterval: 0.1) }
        if app.isRunning { kill(app.processIdentifier, SIGKILL) }
        app.waitUntilExit()
    }
    for _ in 0..<120 {
        guard app.isRunning else { print("Exited during startup"); return false }
        if let rect = window(of: app.processIdentifier) {
            print("Visible main window", rect)
            guard rect.width < screen.frame.width, rect.height < screen.frame.height else {
                print("Expected an ordinary, non-full-screen window.")
                return false
            }
            Thread.sleep(forTimeInterval: 3)
            return app.isRunning && window(of: app.processIdentifier) != nil
        }
        Thread.sleep(forTimeInterval: 0.25)
    }
    print("No main window after 30 s.")
    return false
}
print("Available display", screen.visibleFrame, "scale", screen.backingScaleFactor)
guard try check() else { exit(1) }
print("Signed release launch passed.")
