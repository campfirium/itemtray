/// Judges a drag that did not finish its move: macOS may carry an item only one place.
public enum DragProgress {
    /// True when the item went toward `goal`, so another drag is worth making.
    public static func isCloser(before: Double, after: Double, goal: Double) -> Bool {
        (after - before) * (goal - before) > 0
    }
}
