@testable import DocumentCore
import Testing
@testable import ExtractorFeature

@Suite("Extractor view model")
@MainActor
struct ExtractorViewModelTests {
    func makeViewModel(
        analyzer: any DocumentAnalyzer = ScriptedAnalyzer(delayBetweenWords: .zero)
    ) -> ExtractorViewModel {
        ExtractorViewModel(analyzer: analyzer)
    }

    @Test func analysisStreamsSummaryThenExtractsFields() async {
        let viewModel = makeViewModel()
        viewModel.documentText = "  Pay EGP 500 to Omar by Friday.  "

        viewModel.startAnalysis()
        #expect(viewModel.isAnalyzing)
        await viewModel.waitForAnalysisToFinish()

        #expect(viewModel.phase == .done)
        #expect(viewModel.summary == ScriptedAnalyzer.fakeSummary(for: "Pay EGP 500 to Omar by Friday."))
        #expect(viewModel.fields == ScriptedAnalyzer.fakeFields(for: "Pay EGP 500 to Omar by Friday."))
    }

    @Test(arguments: ["", "   \n  "])
    func blankTextCannotBeAnalyzed(text: String) {
        let viewModel = makeViewModel()
        viewModel.documentText = text

        #expect(!viewModel.canStartAnalysis)
        viewModel.startAnalysis()
        #expect(viewModel.phase == .idle)
    }

    @Test func analysisIsDisabledWhenModelIsNotReady() {
        let viewModel = makeViewModel(analyzer: ScriptedAnalyzer(availability: .unavailable(.modelNotReady)))
        viewModel.documentText = "Some text"
        #expect(!viewModel.canStartAnalysis)
    }

    @Test func summaryErrorShowsReadableMessageAndSkipsFields() async {
        let viewModel = makeViewModel(analyzer: ScriptedAnalyzer(delayBetweenWords: .zero, errorToThrow: .tooLong))
        viewModel.documentText = "Some text"

        viewModel.startAnalysis()
        await viewModel.waitForAnalysisToFinish()

        #expect(viewModel.phase == .failed(AnalysisError.tooLong.errorDescription!))
        #expect(viewModel.fields == nil)
    }

    @Test func fieldsErrorKeepsTheSummary() async {
        let viewModel = makeViewModel(analyzer: SummaryOnlyAnalyzer())
        viewModel.documentText = "Some text"

        viewModel.startAnalysis()
        await viewModel.waitForAnalysisToFinish()

        #expect(viewModel.summary == SummaryOnlyAnalyzer.summary)
        #expect(viewModel.fields == nil)
        #expect(viewModel.phase == .failed(AnalysisError.contentBlocked.errorDescription!))
    }

    @Test func stopDuringSummaryKeepsPartialTextAndSkipsFields() async {
        let viewModel = makeViewModel(analyzer: ScriptedAnalyzer(delayBetweenWords: .milliseconds(20)))
        viewModel.documentText = "Some text"

        viewModel.startAnalysis()
        try? await Task.sleep(for: .milliseconds(70))
        viewModel.stopAnalysis()
        await viewModel.waitForAnalysisToFinish()

        #expect(!viewModel.isAnalyzing)
        #expect(viewModel.summary != ScriptedAnalyzer.fakeSummary(for: "Some text"))
        #expect(viewModel.fields == nil)
    }

    @Test func sampleDocumentReplacesTextAndClearsOldResults() async {
        let viewModel = makeViewModel()
        viewModel.documentText = "Old text"
        viewModel.startAnalysis()
        await viewModel.waitForAnalysisToFinish()

        viewModel.fillWithSampleDocument()

        #expect(viewModel.documentText == SampleDocuments.agreementEmail)
        #expect(viewModel.summary.isEmpty)
        #expect(viewModel.fields == nil)
        #expect(viewModel.phase == .idle)
        #expect(viewModel.canStartAnalysis)
    }
}

/// Summary works, field extraction fails.
private struct SummaryOnlyAnalyzer: DocumentAnalyzer {
    static let summary = "A short summary."

    var availability: AnalyzerAvailability { .available }

    func prewarmModel() {}

    func streamSummary(of documentText: String) -> AsyncThrowingStream<String, any Error> {
        AsyncThrowingStream { continuation in
            continuation.yield(Self.summary)
            continuation.finish()
        }
    }

    func extractFields(from documentText: String) async throws -> DocumentFields {
        throw AnalysisError.contentBlocked
    }
}
