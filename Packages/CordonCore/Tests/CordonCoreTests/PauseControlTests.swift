import CordonCore
import Testing

struct PauseControlTests {
    @Test(arguments: [
        (enabled: 0, paused: false, visible: false),
        (enabled: 0, paused: true, visible: true),
        (enabled: 1, paused: false, visible: true),
        (enabled: 5, paused: false, visible: true),
        (enabled: 3, paused: true, visible: true),
    ])
    func visibility(_ input: (enabled: Int, paused: Bool, visible: Bool)) {
        #expect(PauseControl.isVisible(enabledBlockerCount: input.enabled, isPaused: input.paused) == input.visible)
    }
}
