@testable import DocumentCore
import Testing
@testable import ExtractorFeature

@Suite("Extractor view model")
@MainActor
struct ExtractorViewModelTests {
    func makeViewModel(
        analyzer: ScriptedAnalyzer = ScriptedAnalyzer(delayBetweenWords: .zero)
    ) -> ExtractorViewModel {
        ExtractorViewModel(analyzer: analyzer)
    }

    @Test func summaryStreamsUntilComplete() async {
        let viewModel = makeViewModel()
        viewModel.documentText = "  Pay EGP 500 to Omar by Friday.  "

        viewModel.startSummary()
        #expect(viewModel.isSummarizing)
        await viewModel.waitForSummaryToFinish()

        #expect(viewModel.phase == .done)
        #expect(viewModel.summary == ScriptedAnalyzer.fakeSummary(for: "Pay EGP 500 to Omar by Friday."))
    }

    @Test(arguments: ["", "   \n  "])
    func blankTextCannotBeSummarized(text: String) {
        let viewModel = makeViewModel()
        viewModel.documentText = text

        #expect(!viewModel.canStartSummary)
        viewModel.startSummary()
        #expect(viewModel.phase == .idle)
    }

    @Test func summaryIsDisabledWhenModelIsNotReady() {
        let viewModel = makeViewModel(analyzer: ScriptedAnalyzer(availability: .unavailable(.modelNotReady)))
        viewModel.documentText = "Some text"
        #expect(!viewModel.canStartSummary)
    }

    @Test func errorShowsReadableMessage() async {
        let viewModel = makeViewModel(analyzer: ScriptedAnalyzer(delayBetweenWords: .zero, errorToThrow: .tooLong))
        viewModel.documentText = "Some text"

        viewModel.startSummary()
        await viewModel.waitForSummaryToFinish()

        #expect(viewModel.phase == .failed(AnalysisError.tooLong.errorDescription!))
    }

    @Test func stopKeepsPartialSummaryWithoutError() async {
        let viewModel = makeViewModel(analyzer: ScriptedAnalyzer(delayBetweenWords: .milliseconds(20)))
        viewModel.documentText = "Some text"

        viewModel.startSummary()
        try? await Task.sleep(for: .milliseconds(70))
        viewModel.stopSummary()
        await viewModel.waitForSummaryToFinish()

        #expect(!viewModel.isSummarizing)
        #expect(viewModel.summary != ScriptedAnalyzer.fakeSummary(for: "Some text"))
    }

    @Test func sampleDocumentReplacesTextAndClearsOldSummary() async {
        let viewModel = makeViewModel()
        viewModel.documentText = "Old text"
        viewModel.startSummary()
        await viewModel.waitForSummaryToFinish()

        viewModel.fillWithSampleDocument()

        #expect(viewModel.documentText == SampleDocuments.agreementEmail)
        #expect(viewModel.summary.isEmpty)
        #expect(viewModel.phase == .idle)
        #expect(viewModel.canStartSummary)
    }
}
