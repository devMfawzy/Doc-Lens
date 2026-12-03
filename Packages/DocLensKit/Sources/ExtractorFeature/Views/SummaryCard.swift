import SwiftUI

struct SummaryCard: View {
    let summary: String
    let isStreaming: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Summary", systemImage: "apple.intelligence")
                    .font(.headline)
                Spacer()
                if isStreaming {
                    ProgressView()
                }
            }

            if !summary.isEmpty {
                Text(summary)
                    .textSelection(.enabled)
                    .contentTransition(.opacity)
                    .animation(.easeOut(duration: 0.2), value: summary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary, in: .rect(cornerRadius: 12))
    }
}
