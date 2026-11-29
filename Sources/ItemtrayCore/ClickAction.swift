/// What a left click on an app's status item does.
public enum ClickAction: Equatable {
    case open
    case hide

    /// Opening covers both launching and bringing a running app forward.
    public static func resolve(isRunning: Bool, isFrontmost: Bool) -> ClickAction {
        isRunning && isFrontmost ? .hide : .open
    }
}
