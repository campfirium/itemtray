/// A launcher is an app without a bundle identifier that starts another program. Apps
/// without an identifier are known by their path.
public enum Launcher {
    public static func isLauncher(key: String) -> Bool {
        key.hasPrefix("/") && key.hasSuffix(".app")
    }

    /// Whether a program that appeared after the launcher started can be what it started:
    /// one without an identifier, or one named like the launcher.
    public static func canTrack(name: String, hasIdentifier: Bool, launcherName: String) -> Bool {
        !hasIdentifier || isSimilar(name, launcherName)
    }

    public static func isSimilar(_ name: String, _ launcherName: String) -> Bool {
        let plain = { (text: String) in text.lowercased().filter { $0.isLetter || $0.isNumber } }
        let (one, other) = (plain(name), plain(launcherName))
        guard min(one.count, other.count) >= 3 else { return false }
        return one.contains(other) || other.contains(one)
    }
}
