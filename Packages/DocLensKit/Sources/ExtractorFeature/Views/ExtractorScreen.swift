import DocumentCore
import SwiftUI

/// Main screen: paste a document, tap Analyze, get a summary and the key facts.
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
                    editorAndResults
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

    private var editorAndResults: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                documentEditor
                analyzeOrStopButton
                if viewModel.shouldShowResults {
                    SummaryCard(summary: viewModel.summary, isStreaming: viewModel.phase == .summarizing)
                }
                if viewModel.phase == .extractingFields || viewModel.fields != nil {
                    FieldsCard(fields: viewModel.fields)
                }
                if case .failed(let message) = viewModel.phase {
                    Label(message, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private var documentEditor: some View {
        TextEditor(text: $viewModel.documentText)
            .focused($isEditorFocused)
            // Fixed height: long text scrolls inside the editor, so the results stay on screen.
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
            .disabled(viewModel.isAnalyzing)
    }

    @ViewBuilder
    private var analyzeOrStopButton: some View {
        if viewModel.isAnalyzing {
            Button("Stop", systemImage: "stop.fill", role: .cancel, action: viewModel.stopAnalysis)
                .buttonStyle(.bordered)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
        } else {
            Button("Analyze", systemImage: "text.viewfinder") {
                isEditorFocused = false
                viewModel.startAnalysis()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .disabled(!viewModel.canStartAnalysis)
        }
    }

    private var moreMenu: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis") {
                Button("Paste sample", systemImage: "doc.text", action: viewModel.fillWithSampleDocument)
                Button("Clear", systemImage: "trash", role: .destructive, action: viewModel.clearDocumentAndResults)
            }
            .disabled(viewModel.isAnalyzing)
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
