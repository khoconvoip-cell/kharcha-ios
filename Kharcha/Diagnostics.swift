import Foundation

/// Persistent diagnostics for a device we cannot attach a debugger to.
///
/// iOS gives a Swift app no way to catch its own runtime traps, so this does not
/// pretend to. It records two things: an uncaught Objective-C exception handler,
/// and a session flag that is only cleared on a clean exit. If the flag is still
/// set on the next launch, the previous run died hard — a Swift trap or a
/// system kill — and the app can say so instead of starting silently.
enum Diagnostics {
    private static let sessionKey = "kharcha_session_active"

    static let appVersion: String = {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }()

    private static var directory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    static var logURL: URL { directory.appendingPathComponent("diagnostics.log") }

    /// Call as early as possible at launch. Returns the previous run's report, if any.
    static func beginSession() -> String? {
        let defaults = UserDefaults.standard
        let existing = pendingReport()

        if defaults.bool(forKey: sessionKey) && existing == nil {
            write(
                kind: "unclean exit",
                details: """
                The previous run ended without a clean shutdown and recorded no \
                exception. That normally means the process was killed by the \
                system (memory pressure or a watchdog timeout) or hit a Swift \
                runtime trap, which iOS does not let an app catch.
                """
            )
        }
        defaults.set(true, forKey: sessionKey)

        NSSetUncaughtExceptionHandler { exception in
            Diagnostics.write(
                kind: "uncaught exception \(exception.name.rawValue)",
                details: "\(exception.reason ?? "no reason given")\n\n"
                    + exception.callStackSymbols.joined(separator: "\n")
            )
        }
        return pendingReport()
    }

    /// Call when the app is backgrounded or dismissed normally.
    static func markCleanExit() {
        UserDefaults.standard.set(false, forKey: sessionKey)
    }

    static func record(_ kind: String, _ details: String) {
        write(kind: kind, details: details)
    }

    static func pendingReport() -> String? {
        guard let text = try? String(contentsOf: logURL, encoding: .utf8),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return text
    }

    static func hasPendingReport() -> Bool { pendingReport() != nil }

    static func clearPendingReport() {
        try? FileManager.default.removeItem(at: logURL)
    }

    private static func write(kind: String, details: String) {
        let stamp = ISO8601DateFormatter().string(from: Date())
        let text = """
        Kharcha diagnostics report
        Time: \(stamp)
        App: \(appVersion)
        Kind: \(kind)

        \(details)
        """
        try? text.data(using: .utf8)?.write(to: logURL, options: .atomic)
    }
}
