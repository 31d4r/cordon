/// Decides when the Pause Blocking switch makes sense.
public enum PauseControl {
    /// Pausing only means something while Safari has at least one Cordon blocker on.
    /// A paused app always shows the switch, so nobody gets stuck in a hidden paused state.
    public static func isVisible(enabledBlockerCount: Int, isPaused: Bool) -> Bool {
        isPaused || enabledBlockerCount > 0
    }
}
