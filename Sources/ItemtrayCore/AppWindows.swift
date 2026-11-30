import CoreGraphics

/// Reads the window list to tell whether a program has something to switch to.
public enum AppWindows {
    /// `windows` are entries of `CGWindowListCopyWindowInfo`; only normal, visible ones count.
    public static func contain(_ windows: [[String: Any]], ownedBy pids: Set<Int32>) -> Bool {
        windows.contains { window in
            guard let pid = window[kCGWindowOwnerPID as String] as? Int32, pids.contains(pid) else { return false }
            return window[kCGWindowLayer as String] as? Int == 0
                && (window[kCGWindowAlpha as String] as? Double ?? 0) > 0
        }
    }
}
