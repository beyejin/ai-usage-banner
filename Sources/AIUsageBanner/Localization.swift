import Foundation

enum L10n {
    static var isKorean: Bool {
        Locale.preferredLanguages.first?.lowercased().hasPrefix("ko") == true
    }

    static func text(_ korean: String, _ english: String) -> String {
        isKorean ? korean : english
    }
}
