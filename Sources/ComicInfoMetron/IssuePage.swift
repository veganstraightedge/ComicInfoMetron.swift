//
// IssuePage.swift
// ComicInfoMetron
//

import Foundation

/// An issue's page on Metron's site, such as `https://metron.cloud/issue/saga-2012-1/`.
///
/// Metron addresses issue pages by a slug, which its API can't look up. The slug ends with the
/// issue's number and starts with its series' name, so those are searched for, and the issue whose
/// page this is is picked from what's found.
struct IssuePage: Equatable {
  /// The page's last path part, such as "saga-2012-1".
  let slug: String

  /// The issue's number, the slug's last word.
  let number: String

  /// The slug's other words: the series' name, and sometimes a year.
  private let seriesWords: [String]

  /// The page at `url`, or `nil` when `url` isn't a Metron issue page.
  init?(url: URL) {
    guard url.host() == "metron.cloud" else { return nil }
    let path = url.pathComponents.filter { $0 != "/" }
    guard path.count == 2, path[0] == "issue" else { return nil }

    let words = path[1].split(separator: "-").map(String.init)
    guard words.count >= 2, let number = words.last else { return nil }
    slug = path[1]
    self.number = number
    seriesWords = Array(words.dropLast())
  }

  /// The series' words to search for, one at a time, most telling first: the longest, with years
  /// and other numbers last.
  ///
  /// A word may not be searchable as it is: "wildeys" is how "Wildey's" is written in a slug.
  var searchWords: [String] {
    let lettered = seriesWords.filter { $0.contains(where: \.isLetter) }
    let numbers = seriesWords.filter { !$0.contains(where: \.isLetter) }
    return lettered.enumerated()
      .sorted { ($0.element.count, -$0.offset) > ($1.element.count, -$1.offset) }
      .map(\.element) + numbers
  }

  /// Whether an issue in the series named `series` could have this page, by its slug starting
  /// with the series' name.
  func couldBe(series: String) -> Bool {
    slug.hasPrefix(Self.slug(series) + "-")
  }

  /// `text` as a slug: lowercase ASCII letters and digits, with words joined by hyphens, as Metron
  /// writes its page addresses.
  static func slug(_ text: String) -> String {
    let ascii = text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US"))
      .lowercased()
    let kept = ascii.unicodeScalars.filter { scalar in
      scalar.isASCII && (CharacterSet.alphanumerics.contains(scalar) || scalar == " " || scalar == "-")
    }
    let words = String(String.UnicodeScalarView(kept)).split { $0 == " " || $0 == "-" }
    return words.joined(separator: "-")
  }
}
