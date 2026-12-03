import DocumentCore
import Foundation
import FoundationModels

// What the model fills in. @Generable makes the model answer in exactly this shape
// (guided generation), so there is no JSON parsing and no "almost valid" output.
// These types stay inside OnDeviceAI; the rest of the app only sees DocumentFields.

@Generable
struct GeneratedFields {
    @Guide(description: "A short title for the document, 3 to 8 words")
    var title: String

    @Guide(description: "The main date of the document, copied exactly as written")
    var date: String?

    @Guide(description: "The main total amount, digits only with a dot for decimals, for example 85000 or 1250.50")
    var amount: String?

    @Guide(description: "Three-letter currency code of the amount, for example EGP, SAR, AED, or USD")
    var currencyCode: String?

    @Guide(description: "People and companies involved, by name", .maximumCount(6))
    var parties: [String]

    @Guide(description: "Things someone has to do", .maximumCount(8))
    var actionItems: [GeneratedActionItem]
}

@Generable
struct GeneratedActionItem {
    @Guide(description: "The task, starting with a verb")
    var task: String

    @Guide(description: "Who has to do it, if the document says")
    var owner: String?

    @Guide(description: "The deadline, copied exactly as written")
    var dueDate: String?
}

extension GeneratedFields {
    var documentFields: DocumentFields {
        DocumentFields(
            title: title,
            date: date,
            amount: money,
            parties: parties,
            actionItems: actionItems.map { ActionItem(task: $0.task, owner: $0.owner, dueDate: $0.dueDate) }
        )
    }

    // The model sometimes writes "85,000" even when asked for digits only, so clean it first.
    // An amount without a currency is dropped: "1000" alone could mean anything.
    private var money: Money? {
        guard let amount, let currencyCode, !currencyCode.isEmpty else { return nil }
        let digits = amount.filter { $0.isNumber || $0 == "." }
        guard let value = Decimal(string: digits, locale: Locale(identifier: "en_US_POSIX")), value > 0 else {
            return nil
        }
        return Money(value: value, currencyCode: currencyCode)
    }
}
