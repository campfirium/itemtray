/// What the Automatic Updates setting offers, expressed as the updater's two switches.
public enum UpdateChoice: String, CaseIterable {
    case off, checkOnly, checkAndInstall

    public init(checks: Bool, installs: Bool) {
        if !checks {
            self = .off
        } else {
            self = installs ? .checkAndInstall : .checkOnly
        }
    }

    public var checks: Bool { self != .off }
    public var installs: Bool { self == .checkAndInstall }
}
