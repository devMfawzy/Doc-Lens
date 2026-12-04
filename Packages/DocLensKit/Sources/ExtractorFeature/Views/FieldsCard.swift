import DocumentCore
import SwiftUI

/// Key facts from the document. Shows a spinner while `fields` is nil.
struct FieldsCard: View {
    let fields: DocumentFields?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Key facts", systemImage: "list.bullet.rectangle")
                    .font(.headline)
                Spacer()
                if fields == nil {
                    ProgressView()
                }
            }

            if let fields {
                if fields.isEmpty {
                    Text("No key facts found in this text.")
                        .foregroundStyle(.secondary)
                } else {
                    factRows(for: fields)
                }
            } else {
                Text("Looking for dates, amounts, and people…")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary, in: .rect(cornerRadius: 12))
    }

    @ViewBuilder
    private func factRows(for fields: DocumentFields) -> some View {
        if !fields.title.isEmpty {
            Text(fields.title)
                .font(.title3.bold())
        }
        if let date = fields.date {
            FactRow(iconName: "calendar", label: "Date", value: date)
        }
        if let amount = fields.amount {
            FactRow(iconName: "banknote", label: "Amount", value: amount.displayText)
        }
        if !fields.parties.isEmpty {
            FactRow(iconName: "person.2", label: "People", value: fields.parties.joined(separator: ", "))
        }
        if !fields.actionItems.isEmpty {
            Divider()
            Text("To do")
                .font(.subheadline.bold())
            ForEach(Array(fields.actionItems.enumerated()), id: \.offset) { _, item in
                ActionItemRow(item: item)
            }
        }
    }
}

private struct FactRow: View {
    let iconName: String
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Label(label, systemImage: iconName)
                .foregroundStyle(.secondary)
                .frame(width: 100, alignment: .leading)
            Text(value)
                .textSelection(.enabled)
        }
    }
}

private struct ActionItemRow: View {
    let item: ActionItem

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Image(systemName: "circle")
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(capitalizingFirstLetter(of: item.task))
                if let details = detailsText {
                    Text(details)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // The model copies text from the middle of sentences ("send the brand guidelines", "both sides").
    private func capitalizingFirstLetter(of text: String) -> String {
        text.prefix(1).uppercased() + text.dropFirst()
    }

    // "Sara · due 20 March". Not "by", because some deadlines read "before work starts".
    private var detailsText: String? {
        let owner = item.owner.map(capitalizingFirstLetter(of:))
        let parts = [owner, item.dueDate.map { "due \($0)" }].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

#Preview("Fields") {
    FieldsCard(fields: DocumentFields(
        title: "Website redesign agreement",
        date: "12 March 2026",
        amount: Money(value: 85000, currencyCode: "EGP"),
        parties: ["Nile Digital Studio", "Cairo Bakery"],
        actionItems: [
            ActionItem(task: "Send brand guidelines", owner: "Sara", dueDate: "20 March"),
            ActionItem(task: "Sign the contract"),
        ]
    ))
    .padding()
}

#Preview("Loading") {
    FieldsCard(fields: nil).padding()
}
