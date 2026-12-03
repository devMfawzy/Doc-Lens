import Foundation

/// Key facts pulled out of a document.
public struct DocumentFields: Equatable, Sendable {
    public var title: String
    /// The main date, as written in the document (for example "12 March 2026").
    public var date: String?
    public var amount: Money?
    public var parties: [String]
    public var actionItems: [ActionItem]

    /// Trims every value and drops empty or repeated entries,
    /// because model output often has stray spaces or duplicates.
    public init(
        title: String,
        date: String? = nil,
        amount: Money? = nil,
        parties: [String] = [],
        actionItems: [ActionItem] = []
    ) {
        self.title = title.trimmed
        self.date = date?.trimmed.nilIfEmpty
        self.amount = amount
        self.parties = parties.map(\.trimmed).filter { !$0.isEmpty }.removingDuplicatesIgnoringCase()
        self.actionItems = actionItems.filter { !$0.task.isEmpty }
    }

    /// True when nothing useful was found, so the UI can say so instead of showing an empty card.
    public var isEmpty: Bool {
        title.isEmpty && date == nil && amount == nil && parties.isEmpty && actionItems.isEmpty
    }
}

public struct Money: Equatable, Sendable {
    // Decimal, not Double: 0.1 + 0.2 should be 0.3 when it's money.
    public var value: Decimal
    /// ISO code like "EGP" or "SAR".
    public var currencyCode: String

    public init(value: Decimal, currencyCode: String) {
        self.value = value
        self.currencyCode = currencyCode.trimmed.uppercased()
    }

    /// "EGP 85,000" or "SAR 1,250.50".
    public var displayText: String {
        let number = value.formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "en_US")))
        return "\(currencyCode) \(number)"
    }
}

public struct ActionItem: Equatable, Sendable {
    public var task: String
    public var owner: String?
    /// As written in the document, like "20 March" or "next Friday".
    public var dueDate: String?

    public init(task: String, owner: String? = nil, dueDate: String? = nil) {
        self.task = task.trimmed
        self.owner = owner?.trimmed.nilIfEmpty
        self.dueDate = dueDate?.trimmed.nilIfEmpty
    }
}

// MARK: - Small string helpers

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var nilIfEmpty: String? { isEmpty ? nil : self }
}

extension Array where Element == String {
    func removingDuplicatesIgnoringCase() -> [String] {
        var seen = Set<String>()
        return filter { seen.insert($0.lowercased()).inserted }
    }
}
