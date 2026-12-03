import DocumentCore
import SwiftUI

/// Main screen: paste a document, tap Summarize, watch the summary stream in.
public struct ExtractorScreen: View {
    @Bindable private var viewModel: ExtractorViewModel
    private let onUseDemoMode: (() -> Void)?
    @Environment(\.scenePhase) private var scenePhase
    @FocusState private var isEditorFocused: Bool

    public init(viewModel: ExtractorViewModel, onUseDemoMode: (() -> Void)? = nil) {
        self.viewModel = viewModel
        self.onUseDemoMode = onUseDemoMode
    }

    public var body: some View {
        NavigationStack {
            Group {
                if case .unavailable(let reason) = viewModel.availability {
                    AvailabilityNotice(
                        reason: reason,
                        onCheckAgain: viewModel.refreshAvailability,
                        onUseDemoMode: onUseDemoMode
                    )
                } else {
                    editorAndSummary
                }
            }
            .navigationTitle("DocLens")
            .toolbar { moreMenu }
        }
        .task { viewModel.checkAvailabilityAndPrewarm() }
        .onChange(of: scenePhase) { _, newPhase in
            // User may come back from Settings after turning on Apple Intelligence.
            if newPhase == .active { viewModel.refreshAvailability() }
        }
    }

    private var editorAndSummary: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                documentEditor
                summarizeOrStopButton
                if viewModel.shouldShowSummaryCard {
                    SummaryCard(summary: viewModel.summary, phase: viewModel.phase)
                }
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var documentEditor: some View {
        TextEditor(text: $viewModel.documentText)
            .focused($isEditorFocused)
            // Fixed height: long text scrolls inside the editor, so the summary stays on screen.
            .frame(height: 280)
            .padding(8)
            .scrollContentBackground(.hidden)
            .background(.background.secondary, in: .rect(cornerRadius: 12))
            .overlay(alignment: .topLeading) {
                // TextEditor has no placeholder, so fake one.
                if viewModel.documentText.isEmpty {
                    Text("Paste an email, invoice, or agreement…")
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 16)
                        .allowsHitTesting(false)
                }
            }
            .disabled(viewModel.isSummarizing)
    }

    @ViewBuilder
    private var summarizeOrStopButton: some View {
        if viewModel.isSummarizing {
            Button("Stop", systemImage: "stop.fill", role: .cancel, action: viewModel.stopSummary)
                .buttonStyle(.bordered)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
        } else {
            Button("Summarize", systemImage: "text.badge.star") {
                isEditorFocused = false
                viewModel.startSummary()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .disabled(!viewModel.canStartSummary)
        }
    }

    private var moreMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis") {
                Button("Paste sample", systemImage: "doc.text", action: viewModel.fillWithSampleDocument)
                Button("Clear", systemImage: "trash", role: .destructive, action: viewModel.clearDocumentAndSummary)
            }
            .disabled(viewModel.isSummarizing)
        }
    }
}

#Preview("Available") {
    ExtractorScreen(viewModel: ExtractorViewModel(analyzer: ScriptedAnalyzer()))
}

#Preview("Apple Intelligence off") {
    ExtractorScreen(
        viewModel: ExtractorViewModel(
            analyzer: ScriptedAnalyzer(availability: .unavailable(.appleIntelligenceNotEnabled))
        ),
        onUseDemoMode: {}
    )
}
