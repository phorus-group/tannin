import Foundation

/// One localization layer for the app and its presentation helpers.
public enum L10n {
    public static func translate(_ english: String) -> String {
        english
    }

    /// Localize the template before formatting; argument values are never translated.
    public static func format(_ english: String, _ arguments: String...) -> String {
        String(format: translate(english), arguments: arguments)
    }
}
