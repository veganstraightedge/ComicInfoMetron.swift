import ComicInfo
import Foundation
import Testing

@testable import ComicInfoMetron

/// Keeps each response it's handed in a folder: its URL in `<n>.url` and its body in `<n>.json`,
/// numbered in the order they came.
private struct FolderRecorder: ComicInfo.ResponseRecorder {
  let folder = FileManager.default.temporaryDirectory.appending(path: "MetronRecorderTests-\(UUID().uuidString)")

  init() throws {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
  }

  func record(url: URL, body: Data) throws {
    let number = try FileManager.default.contentsOfDirectory(atPath: folder.path).count / 2 + 1
    try url.absoluteString.write(to: folder.appending(path: "\(number).url"), atomically: true, encoding: .utf8)
    try body.write(to: folder.appending(path: "\(number).json"))
  }

  /// Each kept response's URL, in order.
  func urls() throws -> [String] {
    let count = try FileManager.default.contentsOfDirectory(atPath: folder.path).count / 2
    return try (0..<count).map { index in
      try String(contentsOf: folder.appending(path: "\(index + 1).url"), encoding: .utf8)
    }
  }

  /// The body kept `number`th.
  func body(_ number: Int) throws -> Data {
    try Data(contentsOf: folder.appending(path: "\(number).json"))
  }
}

struct RecorderTests {
  private let issue = ComicInfo.Issue(number: "1", series: "Saga")

  private func metron(token: String = FixtureURLProtocol.token, recorder: FolderRecorder) -> Metron {
    Metron(
      token: token, userAgent: FixtureURLProtocol.userAgent, session: FixtureURLProtocol.session, recorder: recorder)
  }

  @Test func testEachResponseIsHandedToTheRecorderWithItsURL() async throws {
    let recorder = try FolderRecorder()
    let metron = metron(recorder: recorder)

    let match = try #require(try await metron.matches(for: issue).first)
    _ = try await metron.issue(for: match)

    #expect(
      try recorder.urls() == [
        "https://metron.cloud/api/issue/?number=1&series_name=Saga",
        "https://metron.cloud/api/issue/31660/",
      ])
  }

  @Test func testTheBodyIsHandedOverAsMetronSentIt() async throws {
    let recorder = try FolderRecorder()
    let match = try #require(try await metron(recorder: recorder).matches(for: issue).first)
    _ = try await metron(recorder: recorder).issue(for: match)

    let fixture = try #require(
      Bundle.module.url(forResource: "issue_31660", withExtension: "json", subdirectory: "Fixtures"))
    #expect(try recorder.body(2) == Data(contentsOf: fixture))
  }

  @Test func testARefusedRequestIsNotHandedOver() async throws {
    let recorder = try FolderRecorder()

    await #expect(throws: MetronError.httpStatus(401)) {
      try await metron(token: "wrong", recorder: recorder).matches(for: issue)
    }
    #expect(try recorder.urls().isEmpty)
  }
}
