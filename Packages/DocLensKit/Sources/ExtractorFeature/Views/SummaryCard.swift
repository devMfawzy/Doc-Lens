import SwiftUI

struct SummaryCard: View {
    let summary: String
    let phase: ExtractorViewModel.Phase

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Summary", systemImage: "apple.intelligence")
                    .font(.headline)
                Spacer()
                if phase == .summarizing {
                    ProgressView()
                }
            }

            if !summary.isEmpty {
                Text(summary)
                    .textSelection(.enabled)
                    .contentTransition(.opacity)
                    .animation(.easeOut(duration: 0.2), value: summary)
            }

            if case .failed(let message) = phase {
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary, in: .rect(cornerRadius: 12))
    }
}
