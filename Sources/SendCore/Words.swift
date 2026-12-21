// The app's and the broadcast extension's words: one file per language,
// Sources/SendCore/<lang>.lproj/Localizable.strings (Russian the source, then Ukrainian). Code asks for them by key:
// tr("pair.allow"), tr("tvs.show-on", name).
// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import LuchScreenSend

/// The words of one language, and the language this phone reads.
enum WordTable {
    /// Russian, the source: a phone that has neither Russian nor Ukrainian among its languages reads it.
    static let source = "ru"

    /// Ukrainian on a phone that has it before Russian among its languages, Russian on every other one
    /// (ScreenSender.prefersUkrainian, the one rule for the app, the extension and ScreenSender's own words).
    static let language = ScreenSender.prefersUkrainian ? "uk" : source

    /// One language's Localizable.strings in this bundle (the app's or the extension's: both carry SendCore's).
    static func table(_ lang: String, in bundle: Bundle = .main) -> [String: String] {
        guard let path = bundle.path(forResource: "Localizable", ofType: "strings", inDirectory: nil,
                                     forLocalization: lang),
              let words = NSDictionary(contentsOfFile: path) as? [String: String]
        else { return [:] }
        return words
    }

    static let own = table(language)
    static let fallback = language == source ? [:] : table(source)

    /// A key's words in this phone's language; one the language lacks in Russian.
    static func format(_ key: String) -> String {
        own[key] ?? fallback[key] ?? key
    }

    /// The format with the code's values in place of its %@, in order.
    static func render(_ format: String, _ args: [any CustomStringConvertible]) -> String {
        String(format: format, arguments: args.map { String(describing: $0) as NSString })
    }
}

/// The words for `key` in this phone's language, `args` put in place of its %@ in order.
func tr(_ key: String, _ args: any CustomStringConvertible...) -> String {
    WordTable.render(WordTable.format(key), args)
}
