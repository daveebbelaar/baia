import Testing
@testable import __APP_NAME__Kit

@Test("Cleans titles", arguments: [
    ("Buy milk", "Buy milk"),
    ("  Buy   milk  ", "Buy milk"),
    ("Buy\nmilk", "Buy milk"),
])
func cleans(_ input: String, expected: String) {
    #expect(ItemTitle.clean(input) == expected)
}

@Test("Empty text has no title", arguments: ["", "   ", "\n\t"])
func empty(_ input: String) {
    #expect(ItemTitle.clean(input) == nil)
}
