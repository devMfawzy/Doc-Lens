import Foundation
import Testing
@testable import DocumentCore

@Suite("Document fields")
struct DocumentFieldsTests {
    @Test func trimsValuesAndDropsEmptyOnes() {
        let fields = DocumentFields(
            title: "  Website redesign ",
            date: "   ",
            parties: [" Nile Digital Studio", "", "Cairo Bakery "],
            actionItems: [ActionItem(task: "  "), ActionItem(task: " Send brand guidelines ", owner: " ")]
        )

        #expect(fields.title == "Website redesign")
        #expect(fields.date == nil)
        #expect(fields.parties == ["Nile Digital Studio", "Cairo Bakery"])
        #expect(fields.actionItems == [ActionItem(task: "Send brand guidelines")])
    }

    @Test func removesRepeatedPartiesIgnoringCase() {
        let fields = DocumentFields(title: "x", parties: ["Omar Hassan", "omar hassan", "Sara"])
        #expect(fields.parties == ["Omar Hassan", "Sara"])
    }

    @Test func isEmptyOnlyWhenNothingWasFound() {
        #expect(DocumentFields(title: " ").isEmpty)
        #expect(!DocumentFields(title: "", date: "12 March 2026").isEmpty)
    }

    @Test(arguments: [
        (Decimal(85000), "egp", "EGP 85,000"),
        (Decimal(string: "1250.5")!, "SAR", "SAR 1,250.5"),
        (Decimal(string: "99.99")!, " usd ", "USD 99.99"),
    ])
    func moneyDisplayText(value: Decimal, currency: String, expected: String) {
        #expect(Money(value: value, currencyCode: currency).displayText == expected)
    }
}
