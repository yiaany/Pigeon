import AppKit

@MainActor @Observable final class DictationSounds {
    var enabled = UserDefaults.standard.bool(forKey: "dictationSounds") {
        didSet {
            UserDefaults.standard.set(enabled, forKey: "dictationSounds")
            if !enabled { start?.stop(); stop?.stop() }
        }
    }
    private let start = NSSound(named: "Listen")
    private let stop = NSSound(named: "Stop")

    func play(starting: Bool) {
        guard enabled else { return }
        let cue = starting ? start : stop
        cue?.stop()
        cue?.play()
    }
}
