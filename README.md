<p align="center">
  <img src="docs/icon.png" width="128" height="128" alt="HoldNTalk app icon">
</p>

<h1 align="center">HoldNTalk</h1>

<p align="center">
  <b>Hold Fn. Speak. Release. Your words are typed wherever your cursor is.</b><br>
  A tiny, private dictation app for the macOS menu bar.
</p>

---

HoldNTalk turns the Fn key into a push-to-talk button for typing. It works in any app that has a text field: your editor, your browser, Slack, Notes, the terminal.

Transcription runs entirely on your Mac using [Whisper](https://github.com/openai/whisper) large-v3-turbo through [WhisperKit](https://github.com/argmaxinc/WhisperKit). No audio ever leaves the machine. The only network use is a one-time model download from Hugging Face.

<p align="center">
  <img src="docs/how-it-works.svg" width="760" alt="How it works: hold Fn, speak, release, and the text appears at your cursor">
</p>

## Why you might like it

- **Private by design.** Your voice is transcribed on-device. There is no account and no server.
- **Works everywhere.** Text is inserted into whatever field has focus, in any app.
- **Fast.** After the first launch, the model loads in seconds and runs natively on Apple Silicon through Core ML.
- **Stays out of the way.** No Dock icon and no window, only a small icon in the menu bar.
- **Small and readable.** Six Swift files and one dependency. Easy to read, audit and change.

## Requirements

- An Apple Silicon Mac (M1 or later)
- macOS 14 or later
- Xcode, to build it

## Download

Grab the latest `HoldNTalk-x.y.z.dmg` from the [Releases page](https://github.com/feremon/HoldNTalk/releases), open it and drag HoldNTalk to Applications. If macOS says it can't verify the app, go to System Settings > Privacy & Security and click **Open Anyway**.

## Build from source

```bash
git clone https://github.com/feremon/HoldNTalk.git
cd HoldNTalk
./build.sh
open build/HoldNTalk.app
```

The first build fetches WhisperKit and takes a few minutes. To keep the app, move `build/HoldNTalk.app` to `/Applications`. To start it automatically, add it under System Settings > General > Login Items.

## One-time setup

1. **Microphone.** Allow access when macOS asks.
2. **Accessibility.** Open System Settings > Privacy & Security > Accessibility, enable HoldNTalk, then quit and reopen the app. This is what lets it see the Fn key and paste the text.
3. **Fn key.** Open System Settings > Keyboard and set "Press 🌐 key to" to **Do Nothing**. Otherwise macOS opens the emoji picker or its own dictation.
4. **Model download.** Wait for the menu bar icon to change from a download arrow to a microphone. The first launch downloads the model (about 630 MB) and compiles it for your chip, which can take a few minutes. Later launches take seconds.

## Using it

Click into any text field, hold Fn, talk, and release. Taps shorter than 0.3 seconds are ignored, so brushing the key does nothing.

The menu bar icon shows what the app is doing:

| Icon | Meaning |
| --- | --- |
| Download arrow | Loading or downloading the model |
| Microphone | Ready |
| Filled microphone | Listening |
| Ellipsis | Transcribing |
| Warning triangle | Something went wrong; open the menu to read the error |

## Options

Set these from Terminal, then restart the app.

```bash
# Force a language instead of the default
defaults write local.holdntalk language en

# Use a different model from huggingface.co/argmaxinc/whisperkit-coreml
defaults write local.holdntalk model openai_whisper-small.en
```

A smaller model such as `openai_whisper-small.en` downloads faster and uses less memory, at some cost in accuracy.

## Good to know

- **Clipboard.** Text is inserted by pasting, so your clipboard is briefly replaced and then restored. Only plain-text clipboard contents are restored.
- **Rebuilding resets Accessibility.** Every rebuild changes the app's ad-hoc signature, so macOS forgets the Accessibility grant. After rebuilding, remove HoldNTalk from the Accessibility list and add it again.
- **Changing the hotkey.** Edit `fnKeyCode` and the `.function` flag in `Sources/HoldNTalk/HotkeyMonitor.swift`. For example, use key code 61 with `.option` for Right Option.

## How it's built

| File | What it does |
| --- | --- |
| `main.swift` | Starts the app as a menu-bar-only process |
| `AppDelegate.swift` | Menu bar icon, app state, and the record-transcribe-insert flow |
| `HotkeyMonitor.swift` | Watches for the Fn key going down and up |
| `AudioRecorder.swift` | Captures microphone audio while the key is held |
| `Transcriber.swift` | Loads the Whisper model and turns audio into text |
| `TextInserter.swift` | Pastes the text into the focused field and restores the clipboard |

All of these live in `Sources/HoldNTalk/`. The icon source is `Resources/AppIcon.svg`.

## Contributing

Issues and pull requests are welcome. The codebase is deliberately small, so please keep changes focused and dependencies minimal.

Releases are built and published automatically when a version tag is pushed. See [docs/RELEASING.md](docs/RELEASING.md).

## License

Released under the [MIT License](LICENSE).

## Acknowledgements

- [WhisperKit](https://github.com/argmaxinc/WhisperKit) by Argmax, for on-device Whisper on Apple Silicon
- [Whisper](https://github.com/openai/whisper) by OpenAI, for the speech recognition model
