import AppKit
import Darwin
import Foundation

/// Detects running Logitech utilities (Logi Options+, LogiPluginService, Logi Options)
/// that can occupy the HID++ vendor pipe and block Control Box mouse/keyboard setup.
public enum LogitechConflictDetector {
    /// Pure classifier for unit tests and live scans.
    public static func matchingConflicts(
        processNames: [String],
        bundleIDs: [String]
    ) -> [String] {
        let lowerProcesses = processNames.map { $0.lowercased() }
        let lowerBundles = bundleIDs.map { $0.lowercased() }

        var found: [String] = []
        func add(_ label: String) {
            if !found.contains(label) {
                found.append(label)
            }
        }

        if lowerBundles.contains(where: { $0.hasPrefix("com.logi.optionsplus") })
            || lowerProcesses.contains(where: { $0.contains("logioptionsplus") }) {
            add("Logi Options+")
        }

        if lowerBundles.contains(where: { $0.contains("logipluginservice") || $0 == "com.logi.pluginservice" })
            || lowerProcesses.contains(where: { $0.contains("logipluginservice") }) {
            add("LogiPluginService")
        }

        if lowerBundles.contains(where: { $0 == "com.logitech.manager" || $0 == "com.logitech.logioptions" })
            || lowerProcesses.contains(where: { $0 == "logimgrdaemon" || $0 == "logioptions" }) {
            add("Logi Options")
        }

        return found
    }

    /// On-demand scan of running apps and background daemons (no timer, no subprocess).
    public static func runningConflicts() -> [String] {
        let bundleIDs = NSWorkspace.shared.runningApplications.compactMap(\.bundleIdentifier)
        let processNames = runningProcessNames()
        return matchingConflicts(processNames: processNames, bundleIDs: bundleIDs)
    }

    public static func warningMessage(for conflicts: [String]) -> String? {
        guard !conflicts.isEmpty else { return nil }
        let joined = conflicts.joined(separator: ", ")
        return "\(joined) is running and can block Logitech HID++ control. Quit it if buttons, DPI, Bolt pairing, or backlight stop responding."
    }

    private static func runningProcessNames() -> [String] {
        let estimated = proc_listallpids(nil, 0)
        guard estimated > 0 else { return [] }
        var pids = [pid_t](repeating: 0, count: Int(estimated) + 64)
        let filled = pids.withUnsafeMutableBufferPointer { buffer -> Int32 in
            guard let base = buffer.baseAddress else { return 0 }
            return proc_listallpids(base, Int32(buffer.count * MemoryLayout<pid_t>.stride))
        }
        guard filled > 0 else { return [] }
        let count = min(Int(filled), pids.count)

        var names: [String] = []
        names.reserveCapacity(count)
        var nameBuffer = [CChar](repeating: 0, count: 256)
        for index in 0..<count {
            let pid = pids[index]
            guard pid > 0 else { continue }
            let length = proc_name(pid, &nameBuffer, UInt32(nameBuffer.count))
            if length > 0 {
                names.append(String(cString: nameBuffer))
            }
        }
        return names
    }
}
