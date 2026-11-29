import Foundation
import Testing

@testable import ComicInfoMetron

struct IssuePageTests {
  private func page(_ text: String) throws -> IssuePage? {
    IssuePage(url: try #require(URL(string: text)))
  }

  @Test func testAnIssuePageHasASlug() throws {
    let saga = try #require(try page("https://metron.cloud/issue/saga-2012-1/"))
    #expect(saga.slug == "saga-2012-1")
    #expect(saga.number == "1")
  }

  @Test func testASlugIsReadWithoutItsSlash() throws {
    #expect(try page("https://metron.cloud/issue/saga-1")?.slug == "saga-1")
  }

  @Test func testOtherURLsAreNotIssuePages() throws {
    #expect(try page("https://metron.cloud/series/saga-2012/") == nil)
    #expect(try page("https://metron.cloud/issue/saga-1/edit/") == nil)
    #expect(try page("https://metron.cloud/issue/") == nil)
    #expect(try page("https://metron.cloud/issue/1/") == nil)
    #expect(try page("https://example.org/issue/saga-1/") == nil)
  }

  @Test func testTheSeriesIsSearchedForByItsLongestWordsFirst() throws {
    let rio = try #require(try page("https://metron.cloud/issue/doug-wildeys-rio-the-complete-saga-2012-1/"))
    #expect(rio.searchWords == ["complete", "wildeys", "doug", "saga", "rio", "the", "2012"])
  }

  @Test func testASeriesNameStartsTheSlugOfItsIssues() throws {
    let saga = try #require(try page("https://metron.cloud/issue/saga-2012-1/"))
    #expect(saga.couldBe(series: "Saga"))
    #expect(!saga.couldBe(series: "Saga of the Swamp Thing"))

    let rio = try #require(try page("https://metron.cloud/issue/doug-wildeys-rio-the-complete-saga-2012-1/"))
    #expect(rio.couldBe(series: "Doug Wildey's Rio: The Complete Saga"))
    #expect(!rio.couldBe(series: "Rio"))
  }

  @Test func testSlugsAreLowercaseASCIIWordsJoinedByHyphens() {
    #expect(IssuePage.slug("Doug Wildey's Rio: The Complete Saga") == "doug-wildeys-rio-the-complete-saga")
    #expect(IssuePage.slug("Spider-Man / Deadpool") == "spider-man-deadpool")
    #expect(IssuePage.slug("Pokémon Adventures") == "pokemon-adventures")
  }
}
