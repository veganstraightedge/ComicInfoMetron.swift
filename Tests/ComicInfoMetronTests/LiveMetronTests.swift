import ComicInfo
import Foundation
import Testing

@testable import ComicInfoMetron

/// The Metron API token the live tests use, from `METRON_TOKEN`.
enum LiveToken {
  static let metron = ProcessInfo.processInfo.environment["METRON_TOKEN"].flatMap(Metron.nonBlank)
}

/// Calls the real Metron API, and is skipped when `METRON_TOKEN` isn't set.
@Suite(.enabled(if: LiveToken.metron != nil, "METRON_TOKEN is not set"))
struct LiveMetronTests {
  private let metron = Metron(token: LiveToken.metron ?? "", userAgent: "ComicInfoMetronTests/1.0")

  @Test func testSagaNumberOneIsFoundAndFilledIn() async throws {
    let issue = ComicInfo.Issue(number: "1", series: "Saga", year: 2012)

    let matches = try await metron.matches(for: issue)
    let match = try #require(matches.first)
    #expect(match.id == "7997")
    #expect(match.series == "Saga")
    #expect(match.number == "1")

    let found = try await metron.issue(for: match)
    #expect(found.series == "Saga")
    #expect(found.number == "1")
    #expect(found.year == 2012)
    #expect(found.month == 3)
    #expect(found.publisher == "Image Comics")
    #expect(found.writer?.contains("Brian K. Vaughan") == true)
  }

  @Test(arguments: [
    "https://metron.cloud/issue/saga-1/",
    "https://metron.cloud/issue/saga-2012-1/",
    "https://metron.cloud/issue/doug-wildeys-rio-the-complete-saga-2012-1/",
  ])
  func testAnIssueIsReadFromItsPage(page: String) async throws {
    let url = try #require(URL(string: page))

    let found = try #require(try await metron.issue(at: url))
    #expect(found.number == "1")
    #expect(found.webLinks == [page])
  }
}
