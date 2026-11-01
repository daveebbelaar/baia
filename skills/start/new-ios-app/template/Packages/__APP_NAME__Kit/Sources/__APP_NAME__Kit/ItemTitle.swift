import Foundation

/// Cleans what people type before it becomes a title.
/// Keep rules like this in the Kit, so `swift test` proves them in seconds.
public enum ItemTitle {
    /// Trims the ends and folds runs of spaces and newlines into one space.
    /// Returns nil for text with nothing in it.
    public static func clean(_ text: String) -> String? {
        let words = text.split(whereSeparator: \.isWhitespace)
        return words.isEmpty ? nil : words.joined(separator: " ")
    }
}
