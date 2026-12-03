import AppKit
import AVFoundation
import ApplicationServices

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private enum State {
        case loading, ready, recording, transcribing
        case failed(String)
    }

    /// Recordings shorter than this are treated as an accidental tap and dropped.
    private let minimumSeconds = 0.3

    private var statusItem: NSStatusItem!
    private let statusLine = NSMenuItem(title: "Starting…", action: nil, keyEquivalent: "")

    private let recorder = AudioRecorder()
    private let transcriber = Transcriber()
    private let hotkey = HotkeyMonitor()

    private var modelLoaded = false
    private var state: State = .loading { didSet { render() } }

    // MARK: - Launch

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpMenu()
        requestPermissions()

        hotkey.onPress = { [weak self] in self?.beginRecording() }
        hotkey.onRelease = { [weak self] in self?.endRecording() }
        hotkey.start()

        loadModel()
    }

    private func setUpMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        let menu = NSMenu()
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit HoldNTalk",
                                action: #selector(NSApplication.terminate(_:)),
                                keyEquivalent: "q"))
        statusItem.menu = menu
        render()
    }

    private func requestPermissions() {
        // Microphone: shows the system prompt the first time.
        AVCaptureDevice.requestAccess(for: .audio) { _ in }

        // Accessibility: needed to see the Fn key globally and to send Cmd+V.
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    private func loadModel() {
        state = .loading
        let model = Settings.model
        Task {
            do {
                try await transcriber.load(model: model)
                modelLoaded = true
                state = .ready
            } catch {
                state = .failed("Model failed to load: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Hold to talk

    private func beginRecording() {
        guard modelLoaded, case .ready = state else { return }
        do {
            try recorder.start()
            state = .recording
        } catch {
            state = .failed("Microphone error: \(error.localizedDescription)")
            recoverSoon()
        }
    }

    private func endRecording() {
        guard case .recording = state else { return }
        let samples = recorder.stop()

        guard Double(samples.count) / AudioRecorder.sampleRate >= minimumSeconds else {
            state = .ready
            return
        }

        state = .transcribing
        Task {
            do {
                let text = try await transcriber.transcribe(samples, language: Settings.language)
                if !text.isEmpty {
                    TextInserter.insert(text)
                }
                state = .ready
            } catch {
                state = .failed("Transcription failed: \(error.localizedDescription)")
                recoverSoon()
            }
        }
    }

    /// After a transient error, go back to ready so the next key press works.
    private func recoverSoon() {
        guard modelLoaded else { return }
        Task {
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            if case .failed = state { state = .ready }
        }
    }

    // MARK: - Menu bar rendering

    private func render() {
        let symbol: String
        let text: String
        switch state {
        case .loading:
            symbol = "arrow.down.circle"
            text = "Loading model (first run downloads it)…"
        case .ready:
            symbol = "mic"
            text = "Ready — hold Fn to dictate"
        case .recording:
            symbol = "mic.fill"
            text = "Listening…"
        case .transcribing:
            symbol = "ellipsis.circle"
            text = "Transcribing…"
        case .failed(let message):
            symbol = "exclamationmark.triangle"
            text = message
        }
        statusLine.title = text
        if let button = statusItem?.button {
            let image = NSImage(systemSymbolName: symbol, accessibilityDescription: text)
            image?.isTemplate = true
            button.image = image
            button.toolTip = text
        }
    }
}

/// Optional overrides, set from Terminal with `defaults write local.holdntalk <key> <value>`.
enum Settings {
    /// WhisperKit model folder name from huggingface.co/argmaxinc/whisperkit-coreml.
    static var model: String {
        UserDefaults.standard.string(forKey: "model")
            ?? "openai_whisper-large-v3-v20240930_turbo_632MB"
    }

    /// Two-letter language code such as "en". Leave unset for WhisperKit's default.
    static var language: String? {
        UserDefaults.standard.string(forKey: "language")
    }
}
