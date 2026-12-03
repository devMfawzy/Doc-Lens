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
        case done
        case failed(String)
    }

    public var documentText = ""
    public private(set) var summary = ""
    public private(set) var phase: Phase = .idle
    public private(set) var availability: AnalyzerAvailability

    private let analyzer: any DocumentAnalyzer
    private var summaryTask: Task<Void, Never>?

    public init(analyzer: any DocumentAnalyzer) {
        self.analyzer = analyzer
        self.availability = analyzer.availability
    }

    public var isSummarizing: Bool { phase == .summarizing }

    public var canStartSummary: Bool {
        availability == .available && !isSummarizing && !trimmedDocumentText.isEmpty
    }

    public var shouldShowSummaryCard: Bool { phase != .idle || !summary.isEmpty }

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

    // MARK: - Summary

    public func startSummary() {
        guard canStartSummary else { return }

        let textToSummarize = trimmedDocumentText
        summary = ""
        phase = .summarizing

        summaryTask = Task {
            do {
                for try await summarySoFar in analyzer.streamSummary(of: textToSummarize) {
                    summary = summarySoFar
                }
                phase = summary.isEmpty ? .idle : .done
            } catch {
                // If the user tapped Stop, keep what we got and don't show an error.
                phase = Task.isCancelled ? .done : .failed(userFacingMessage(for: error))
            }
        }
    }

    public func stopSummary() {
        summaryTask?.cancel()
    }

    // MARK: - Editing

    public func fillWithSampleDocument() {
        guard !isSummarizing else { return }
        documentText = SampleDocuments.agreementEmail
        clearSummary()
    }

    public func clearDocumentAndSummary() {
        guard !isSummarizing else { return }
        documentText = ""
        clearSummary()
    }

    /// For tests: waits until the running summary finishes.
    func waitForSummaryToFinish() async {
        await summaryTask?.value
    }

    // MARK: - Helpers

    private var trimmedDocumentText: String {
        documentText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func clearSummary() {
        summary = ""
        phase = .idle
    }

    private func userFacingMessage(for error: any Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? AnalysisError.failed.localizedDescription
    }
}
