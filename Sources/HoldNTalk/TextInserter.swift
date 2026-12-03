import AppKit
import CoreGraphics

/// Puts text into whichever field has keyboard focus by pasting it (Cmd+V),
/// then restores the previous clipboard text. Requires Accessibility permission.
enum TextInserter {
    private static let vKeyCode: CGKeyCode = 9

    @MainActor
    static func insert(_ text: String) {
        let pasteboard = NSPasteboard.general
        let previous = pasteboard.string(forType: .string)

        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        // Give the pasteboard a moment to settle before pasting.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            sendPaste()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                guard let previous else { return }
                pasteboard.clearContents()
                pasteboard.setString(previous, forType: .string)
            }
        }
    }

    private static func sendPaste() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let down = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true)
        let up = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false)
        down?.flags = .maskCommand
        up?.flags = .maskCommand
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
