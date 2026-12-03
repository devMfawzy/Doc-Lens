import DocumentCore
import Foundation
import Observation

/// Screen state for the extractor. It only knows `DocumentAnalyzer`,
/// not which model is behind it.
@MainActor
@Observable
public final class ExtractorViewModel {
    public enum Phase: Equatable {
        case idle
        case summarizing
        case extractingFields
        case done
        case failed(String)
    }

    public var documentText = ""
    public private(set) var summary = ""
    public private(set) var fields: DocumentFields?
    public private(set) var phase: Phase = .idle
    public private(set) var availability: AnalyzerAvailability

    private let analyzer: any DocumentAnalyzer
    private var analysisTask: Task<Void, Never>?

    public init(analyzer: any DocumentAnalyzer) {
        self.analyzer = analyzer
        self.availability = analyzer.availability
    }

    public var isAnalyzing: Bool { phase == .summarizing || phase == .extractingFields }

    public var canStartAnalysis: Bool {
        availability == .available && !isAnalyzing && !trimmedDocumentText.isEmpty
    }

    public var shouldShowResults: Bool { phase != .idle || !summary.isEmpty }

    // MARK: - Availability

    public func checkAvailabilityAndPrewarm() {
        refreshAvailability()
        if availability == .available {
            analyzer.prewarmModel()
        }
    }

    public func refreshAvailability() {
        availability = analyzer.availability
    }

    // MARK: - Analysis

    /// Streams the summary first, then extracts the fields.
    public func startAnalysis() {
        guard canStartAnalysis else { return }

        let textToAnalyze = trimmedDocumentText
        clearResults()
        phase = .summarizing

        analysisTask = Task {
            do {
                for try await summarySoFar in analyzer.streamSummary(of: textToAnalyze) {
                    summary = summarySoFar
                }
                // One request at a time: the on-device model handles them one by one anyway,
                // and the user can already read the summary while the fields load.
                try Task.checkCancellation()
                phase = .extractingFields
                fields = try await analyzer.extractFields(from: textToAnalyze)
                phase = .done
            } catch {
                // If the user tapped Stop, keep what we got and don't show an error.
                phase = Task.isCancelled ? .done : .failed(userFacingMessage(for: error))
            }
        }
    }

    public func stopAnalysis() {
        analysisTask?.cancel()
    }

    // MARK: - Editing

    public func fillWithSampleDocument() {
        guard !isAnalyzing else { return }
        documentText = SampleDocuments.agreementEmail
        clearResults()
    }

    public func clearDocumentAndResults() {
        guard !isAnalyzing else { return }
        documentText = ""
        clearResults()
    }

    /// For tests: waits until the running analysis finishes.
    func waitForAnalysisToFinish() async {
        await analysisTask?.value
    }

    // MARK: - Helpers

    private var trimmedDocumentText: String {
        documentText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func clearResults() {
        summary = ""
        fields = nil
        phase = .idle
    }

    private func userFacingMessage(for error: any Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? AnalysisError.failed.localizedDescription
    }
}
