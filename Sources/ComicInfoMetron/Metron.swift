//
// Metron.swift
// ComicInfoMetron
//

import ComicInfo
import Foundation

/// Looks up comic details in [Metron](https://metron.cloud).
///
/// ```swift
/// let metron = Metron(token: token, userAgent: "MyApp/1.0")
/// let matches = try await metron.matches(for: issue)
/// let found = try await metron.issue(for: matches[0])
/// let updated = issue.fillingBlanks(from: found)
/// ```
///
/// Whatever shows Metron's data credits and links back to it. Requests are made with a Metron
/// account's API token.
public struct Metron: ComicInfo.MetadataSource {
  public let name = "Metron"
  public let homeURL = URL(string: "https://metron.cloud/")!

  private let client: Client

  /// - Parameters:
  ///   - token: The account's Metron API token.
  ///   - userAgent: Names the app, such as "MyApp/1.0".
  ///   - session: The URL session requests are made with.
  ///   - recorder: Handed each response Metron answers with, as Metron sent it, such as to keep it
  ///     on disk. Refused requests aren't handed to it.
  public init(
    token: String, userAgent: String, session: URLSession = .shared,
    recorder: (any ComicInfo.ResponseRecorder)? = nil
  ) {
    client = Client(token: token, userAgent: userAgent, session: session, recorder: recorder)
  }

  public func missingDetails(for issue: ComicInfo.Issue) -> String? {
    guard Self.isBlank(issue.series) || Self.isBlank(issue.number) else { return nil }
    return "Metron needs a Series and a Number to search for."
  }

  /// The issues with the issue's number in every series whose name contains its series, best first.
  ///
  /// When the issue has a year, only issues with a cover dated that year are asked for.
  public func matches(for issue: ComicInfo.Issue) async throws -> [ComicInfo.Match] {
    let series = Self.nonBlank(issue.series) ?? ""
    let number = Self.nonBlank(issue.number) ?? ""
    let found = try await client.findIssues(series: series, number: number, coverYear: issue.year)
    return found.map(Self.match).ranked(for: issue)
  }

  /// The issue in a response Metron answered with for one issue, `issue/<id>/`, such as one a
  /// recorder kept, read as `issue(for:)` reads it, with no network.
  public static func issue(fromResponse body: Data) throws -> ComicInfo.Issue {
    let found: Responses.Issue = try Client.decode(body)
    return IssueMapping(issue: found).issue
  }

  public func issue(for match: ComicInfo.Match) async throws -> ComicInfo.Issue {
    guard let id = Int(match.id) else { throw MetronError.invalidIssueID(match.id) }
    let found = try await client.issue(id)
    return IssueMapping(issue: found).issue
  }

  /// The issue whose Metron page is `url`, such as `https://metron.cloud/issue/saga-2012-1/`, or
  /// `nil` for any other URL.
  ///
  /// Metron's API can't look up a page's slug, so the issues with its number in series named like
  /// it are searched for, one of the series' words at a time, and the one whose page is `url` is
  /// kept. It throws `MetronError.noIssue` when none of them is.
  public func issue(at url: URL) async throws -> ComicInfo.Issue? {
    guard let page = IssuePage(url: url) else { return nil }

    for word in page.searchWords.prefix(Self.searchesPerPage) {
      let found = try await client.findIssues(series: word, number: page.number, coverYear: nil)
      guard !found.isEmpty else { continue }

      // Every series named like the page's has each of its words, so the first word that finds
      // any issues finds this one, if Metron has it.
      for candidate in found where page.couldBe(series: candidate.series.name ?? "") {
        let issue = try await client.issue(candidate.id)
        if let resourceURL = issue.resourceUrl.flatMap(URL.init(string:)), IssuePage(url: resourceURL) == page {
          return IssueMapping(issue: issue).issue
        }
      }
      break
    }
    throw MetronError.noIssue(at: url)
  }

  /// How many of a page's words are searched for, at most, before it isn't found.
  private static let searchesPerPage = 3

  /// One issue from the issue list as a match.
  ///
  /// Metron's issue pages are addressed by a slug, which the list doesn't have, so it has no site URL.
  private static func match(_ found: Responses.IssueSummary) -> ComicInfo.Match {
    let series = found.series.name ?? ""
    let heading = nonBlank(found.displayName) ?? "\(series) #\(found.number ?? "")"
    return ComicInfo.Match(
      id: String(found.id),
      heading: heading,
      series: series,
      number: found.number,
      coverDate: found.coverDate,
      details: "Cover date " + (nonBlank(found.coverDate) ?? "unknown")
    )
  }

  static func nonBlank(_ text: String?) -> String? {
    guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
    return text
  }

  private static func isBlank(_ text: String?) -> Bool { nonBlank(text) == nil }
}
