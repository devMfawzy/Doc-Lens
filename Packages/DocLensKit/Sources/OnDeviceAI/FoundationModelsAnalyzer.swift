import DocumentCore
import Foundation
import FoundationModels

/// Runs the analysis on Apple's on-device model (Foundation Models framework).
public struct FoundationModelsAnalyzer: DocumentAnalyzer {
    private let model: SystemLanguageModel

    public init(model: SystemLanguageModel = .default) {
        self.model = model
    }

    public var availability: AnalyzerAvailability {
        switch model.availability {
        case .available:
            .available
        case .unavailable(.deviceNotEligible):
            .unavailable(.deviceNotEligible)
        case .unavailable(.appleIntelligenceNotEnabled):
            .unavailable(.appleIntelligenceNotEnabled)
        case .unavailable(.modelNotReady):
            .unavailable(.modelNotReady)
        case .unavailable:
            .unavailable(.unknown)
        }
    }

    public func prewarmModel() {
        makeSummarySession().prewarm()
    }

    public func streamSummary(of documentText: String) -> AsyncThrowingStream<String, any Error> {
        // New session for every summary: there is no chat history to keep,
        // and an empty session leaves the whole context window for the document.
        let session = makeSummarySession()
        let prompt = SummaryPrompts.summaryPrompt(for: documentText)

        return AsyncThrowingStream { continuation in
            let streamingTask = Task {
                do {
                    // Each snapshot holds the full text so far, so the UI can just replace it.
                    for try await snapshot in session.streamResponse(to: prompt) {
                        continuation.yield(snapshot.content)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: AnalysisError(convertingModelError: error))
                }
            }
            continuation.onTermination = { _ in streamingTask.cancel() }
        }
    }

    public func extractFields(from documentText: String) async throws -> DocumentFields {
        let session = LanguageModelSession(model: model, instructions: FieldPrompts.instructions)
        do {
            let response = try await session.respond(
                to: FieldPrompts.extractionPrompt(for: documentText),
                generating: GeneratedFields.self,
                // Greedy = always pick the most likely token. Extraction should give
                // the same answer every time, not a creative one.
                options: GenerationOptions(samplingMode: .greedy)
            )
            return response.content.documentFields
        } catch {
            throw AnalysisError(convertingModelError: error)
        }
    }

    private func makeSummarySession() -> LanguageModelSession {
        LanguageModelSession(model: model, instructions: SummaryPrompts.instructions)
    }
}
