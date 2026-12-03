import Foundation

/// Fake analyzer that never calls a model.
/// I use it for previews, unit tests, and demo mode on devices without Apple Intelligence.
public struct ScriptedAnalyzer: DocumentAnalyzer {
    public let availability: AnalyzerAvailability
    private let delayBetweenWords: Duration
    private let errorToThrow: AnalysisError?

    /// - Parameters:
    ///   - delayBetweenWords: use `.zero` in tests.
    ///   - errorToThrow: if set, the stream stops halfway and throws this error.
    public init(
        availability: AnalyzerAvailability = .available,
        delayBetweenWords: Duration = .milliseconds(30),
        errorToThrow: AnalysisError? = nil
    ) {
        self.availability = availability
        self.delayBetweenWords = delayBetweenWords
        self.errorToThrow = errorToThrow
    }

    public func prewarmModel() {}

    public func streamSummary(of documentText: String) -> AsyncThrowingStream<String, any Error> {
        let words = Self.fakeSummary(for: documentText).split(separator: " ").map(String.init)
        let delay = delayBetweenWords
        let errorToThrow = errorToThrow

        return AsyncThrowingStream { continuation in
            let streamingTask = Task {
                var summarySoFar = ""
                for (index, word) in words.enumerated() {
                    if delay > .zero { try? await Task.sleep(for: delay) }
                    if Task.isCancelled { break }

                    if let errorToThrow, index == words.count / 2 {
                        continuation.finish(throwing: errorToThrow)
                        return
                    }

                    summarySoFar += summarySoFar.isEmpty ? word : " " + word
                    continuation.yield(summarySoFar)
                }
                continuation.finish()
            }
            // The UI stopped listening (user tapped Stop), so stop producing words.
            continuation.onTermination = { _ in streamingTask.cancel() }
        }
    }

    public func extractFields(from documentText: String) async throws -> DocumentFields {
        if delayBetweenWords > .zero { try await Task.sleep(for: .milliseconds(500)) }
        if let errorToThrow { throw errorToThrow }
        return Self.fakeFields(for: documentText)
    }

    // Only the title comes from the text. The rest is fixed so the demo always shows every field.
    static func fakeFields(for documentText: String) -> DocumentFields {
        let firstLine = documentText.split(whereSeparator: \.isNewline).first.map(String.init) ?? ""
        return DocumentFields(
            title: String(firstLine.prefix(60)),
            date: "Demo date",
            amount: Money(value: 1000, currencyCode: "EGP"),
            parties: ["Demo person"],
            actionItems: [ActionItem(task: "Demo task", owner: "Demo person")]
        )
    }

    static func fakeSummary(for documentText: String) -> String {
        let words = documentText.split(whereSeparator: \.isWhitespace)
        let firstWords = words.prefix(12).joined(separator: " ")
        return "Demo mode, no model was used. The document has \(words.count) words and starts with: \"\(firstWords)…\""
    }
}
