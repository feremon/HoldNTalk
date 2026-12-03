import Foundation
import WhisperKit

/// Runs Whisper fully on-device through WhisperKit (CoreML).
actor Transcriber {
    enum TranscriberError: LocalizedError {
        case notLoaded
        var errorDescription: String? { "The speech model is not loaded yet." }
    }

    private var whisperKit: WhisperKit?

    /// Downloads the model on first use (cached afterwards) and loads it.
    func load(model: String) async throws {
        let kit = try await WhisperKit(WhisperKitConfig(model: model))
        whisperKit = kit
        // Warm up so the first real dictation is not slow.
        let silence = [Float](repeating: 0, count: Int(AudioRecorder.sampleRate))
        _ = try? await kit.transcribe(audioArray: silence)
    }

    func transcribe(_ samples: [Float], language: String?) async throws -> String {
        guard let whisperKit else { throw TranscriberError.notLoaded }

        var options = DecodingOptions()
        options.skipSpecialTokens = true
        options.withoutTimestamps = true
        if let language {
            options.language = language
        }

        let results = try await whisperKit.transcribe(audioArray: samples, decodeOptions: options)
        return results
            .map { $0.text }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
