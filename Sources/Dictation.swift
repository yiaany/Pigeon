import AppKit
import AVFoundation
import Observation

@MainActor @Observable final class Dictation {
    enum ModelState: Equatable { case missing, downloading(Double), warming, ready, failed(String) }
    let history: History
    let overlay = Overlay()
    let hotkey = Hotkey()
    let sounds = DictationSounds()
    private var audioStarted = false
    private let engine = SpeechEngine()
    private var download: Task<Void, Never>?
    private var active: Session?
    private var processing: [Session] = []
    private var recoverable: Session?
    private var lastDelivery: Task<Void, Never>?
    private(set) var model: ModelState = .missing
    private(set) var microphone = false
    private(set) var access = false
    private(set) var listeningForKey = false
    var ready: Bool { model == .ready && microphone && access && listeningForKey }
    var recording: Bool { active != nil }
    var shortcut: Shortcut {
        didSet { hotkey.shortcut = shortcut; shortcut.save(to: .standard) }
    }
    var pasteShortcut: Shortcut? {
        didSet {
            hotkey.pasteShortcut = pasteShortcut
            if let pasteShortcut { pasteShortcut.save(to: .standard, forKey: "pasteShortcut") }
            else { UserDefaults.standard.set(Data(), forKey: "pasteShortcut") }
        }
    }
    var style: DictationStyle {
        didSet {
            let defaults = UserDefaults.standard
            defaults.set(!style.digits, forKey: "spellNumbers")
            defaults.set(style.fillers, forKey: "fillers")
            defaults.set(style.repeats, forKey: "repeats")
        }
    }
    init(history: History = History()) {
        self.history = history
        let defaults = UserDefaults.standard
        let binding = Shortcut.load(from: defaults)
        shortcut = binding
        pasteShortcut = Shortcut.loadPaste(from: defaults, avoiding: binding)
        style = .init(digits: !defaults.bool(forKey: "spellNumbers"), fillers: defaults.bool(forKey: "fillers"), repeats: defaults.bool(forKey: "repeats"))
        hotkey.shortcut = shortcut
        hotkey.pasteShortcut = pasteShortcut
        hotkey.pasteLast = { [weak self] in self?.pasteLast() }
        hotkey.handle = { [weak self] action in
            switch action { case .begin: self?.begin(); case .finish: self?.finish() }
        }
        hotkey.cancel = { [weak self] in self?.cancel() }
        hotkey.escapeDrag = { [weak self] in self?.overlay.endDrag() ?? false }
        hotkey.lock = { [weak self] in self?.overlay.lock() }
        overlay.finish = { [weak self] in self?.finish() }
        overlay.cancel = hotkey.cancel
        overlay.undo = { [weak self] in self?.undo() }
        overlay.dismiss = { [weak self] in self?.dismiss() }
    }
    func launch() {
        let process = ProcessInfo.processInfo
        guard !process.arguments.contains("-XCTest"), process.environment["XCTestConfigurationFilePath"] == nil,
              process.environment["XCTestBundlePath"] == nil, NSClassFromString("XCTestCase") == nil else { return }
        if model == .missing && ModelFiles.current.installed { prepare(download: false) }
        refreshPermissions()
    }
    func refreshPermissions() {
        microphone = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        access = AXIsProcessTrusted()
        listeningForKey = access && hotkey.install()
        hotkey.canDictate = microphone && model == .ready && listeningForKey
    }
    func allowMic() async {
        if AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            _ = await AVCaptureDevice.requestAccess(for: .audio)
            refreshPermissions()
        } else { settings("Microphone") }
    }
    func settings(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }
    func cancelDownload() { download?.cancel() }
    func prepare(download fetch: Bool) {
        guard download == nil else { return }
        let files = ModelFiles.current
        model = fetch ? .downloading(0) : .warming
        // Start local weights immediately, even while the main actor builds the first window.
        let preload = fetch ? nil : Task.detached(priority: .userInitiated) { [engine] in
            try await engine.prepare(files)
        }
        download = Task {
            defer { download = nil }
            do {
                if fetch {
                    try await files.install { value in
                        Task { @MainActor in
                            if case .downloading(let old) = self.model, value > old { self.model = .downloading(value) }
                        }
                    }
                    try Task.checkCancellation()
                    model = .warming
                    try await engine.prepare(files)
                } else {
                    try await preload?.value
                }
                model = .ready
                refreshPermissions()
            } catch { model = Task.isCancelled ? .missing : .failed(error.localizedDescription) }
        }
    }

    private var pasting = false
    private func pasteLast() {
        guard !pasting, !recording, processing.isEmpty else { return }
        guard let target = Destination.capture() else {
            notice("Focus a text field to paste.")
            return
        }
        do {
            guard let text = try history.latestText() else { notice("No dictations in History."); return }
            pasting = true
            Task {
                defer { pasting = false }
                if !(await Insertion.send(text, to: target)), !recording, processing.isEmpty {
                    notice("Couldn’t paste. Copy from History.")
                }
            }
        } catch { notice("Couldn’t read History.") }
    }

    func toggle() {
        if recording { finish() }
        else { hotkey.trigger.lock(at: ProcessInfo.processInfo.systemUptime); begin() }
    }
    private func begin() {
        guard active == nil else { return }
        guard ready else { hotkey.trigger = Trigger(); return }
        dismiss()
        audioStarted = false
        overlay.handsFree = hotkey.trigger.lockedAt != nil
        overlay.levels = Array(repeating: 0, count: 13)
        overlay.show(.listening)
        do {
            let session = try Session(engine: engine, terms: history.terms, style: style, meter: { [weak self] id, values in
                guard let self, active?.id == id else { return }
                if !audioStarted {
                    audioStarted = true
                    active?.recorder.receivedAudio()
                    sounds.play(starting: true)
                }
                overlay.levels = values
            }, disconnect: { [weak self] id in
                if self?.active?.id == id { self?.finish() }
            })
            active = session
            hotkey.canCancel = true
            Task {
                if case .failure = await session.result.result, active === session { finish() }
            }
        } catch { hotkey.trigger = Trigger(); notice("Check your microphone and try again.") }
    }
    func finish() {
        guard let session = active else { return }
        hotkey.trigger = Trigger()
        active = nil
        session.recorder.stop()
        if audioStarted { sounds.play(starting: false) }
        enqueue(session)
    }
    private func enqueue(_ session: Session) {
        processing.append(session)
        hotkey.canCancel = true
        overlay.show(.processing)
        let previous = lastDelivery
        lastDelivery = Task {
            await previous?.value
            defer {
                processing.removeAll { $0 === session }
                if processing.isEmpty { lastDelivery = nil }
                hotkey.canCancel = recording || !processing.isEmpty
            }
            let result = await session.result.result
            guard !session.cancelled, !session.committed else { return }
            session.committed = true
            let ownsUI = active == nil && processing.last === session && recoverable == nil
            if ownsUI { overlay.show(.idle); hotkey.canCancel = false }
            switch result {
            case .success(let entry?):
                history.save(entry)
                let inserted: Bool
                if let target = session.destination { inserted = await Insertion.send(entry.text, to: target) }
                else { inserted = false }
                if !inserted && active == nil && processing.last === session && recoverable == nil {
                    notice("Transcript available in History")
                }
            case .success(nil): if ownsUI { notice("No speech detected") }
            case .failure: if ownsUI { notice("Couldn’t transcribe. Check your microphone.") }
            }
        }
    }
    func cancel() {
        guard let session = active ?? processing.last, !session.committed, !session.cancelled else { return }
        hotkey.trigger = Trigger(); hotkey.canCancel = false
        active = nil
        session.recorder.stop()
        session.cancelled = true
        recoverable = session
        overlay.show(.cancelled, seconds: 6)
    }
    private func undo() {
        guard let session = recoverable else { return }
        recoverable = nil; session.cancelled = false
        if !processing.contains(where: { $0 === session }) { enqueue(session) }
        else { hotkey.canCancel = true; overlay.show(.processing) }
    }
    private func dismiss() {
        recoverable?.result.cancel(); recoverable = nil
        overlay.show(.idle)
    }
    private func notice(_ message: String) { overlay.show(.notice(message), seconds: 3) }
}
