import Foundation

/// Something that can summarize a document. The screen only knows this protocol,
/// so tests and previews can use a fake instead of the real model.
public protocol DocumentAnalyzer: Sendable {
    /// Can change while the app is running (model download finishes, user turns on
    /// Apple Intelligence), so read it again when the app comes back to the foreground.
    var availability: AnalyzerAvailability { get }

    /// Loads the model early so the first answer comes back faster.
    func prewarmModel()

    /// Streams a short summary of `documentText`.
    /// Every value is the whole summary so far, not just the new words.
    func streamSummary(of documentText: String) -> AsyncThrowingStream<String, any Error>

    /// Pulls out the title, main date, amount, people involved, and tasks.
    func extractFields(from documentText: String) async throws -> DocumentFields
}

public enum AnalyzerAvailability: Equatable, Sendable {
    case available
    case unavailable(Reason)

    public enum Reason: Equatable, Sendable {
        case deviceNotEligible
        case appleIntelligenceNotEnabled
        case modelNotReady
        case unknown
    }
}
