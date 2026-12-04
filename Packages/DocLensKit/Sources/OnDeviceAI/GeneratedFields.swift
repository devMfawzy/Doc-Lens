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

    // Asking the model to convert "85,000" to digits gave "85.0", so it copies the text
    // and the code below does the conversion.
    @Guide(description: "The main total amount, copied exactly as written, for example 85,000 or 1,250.50")
    var amount: String?

    @Guide(description: "Three-letter currency code of the amount, for example EGP, SAR, AED, or USD")
    var currencyCode: String?

    @Guide(description: "People and companies involved, by name", .maximumCount(6))
    var parties: [String]

    // "Things someone has to do" skipped tasks shared by several people
    // ("Both sides to sign the contract"), so the guide asks for every task.
    // Known limit: on a text with no tasks, the model may still list one.
    @Guide(description: "Every task in the document, one per item, including tasks shared by several people or with no date", .maximumCount(8))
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

    // "EGP 85,000" -> 85000. Commas are thousands separators here.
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
