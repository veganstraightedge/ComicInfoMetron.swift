# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.3.0] - 2026-12-02

### Added

- **`Metron(recorder:)`**: a `ComicInfo.ResponseRecorder`, handed each response Metron answers with, as Metron sent it, such as [ComicInfoLocal.swift](https://github.com/veganstraightedge/ComicInfoLocal.swift)'s, to keep. Refused requests aren't handed to it. Needs ComicInfo.swift 1.12.0.
- **`Metron.issue(fromResponse:)`**: the issue in a kept response for one issue, read as `issue(for:)` reads it, with no network.

## [0.2.0] - 2026-11-28

### Added

- **`issue(at:)`**: the issue whose Metron page is a URL, such as one a person pasted. It's `nil` for any other URL. The page's slug can't be looked up in Metron's API, so its number and series words are searched for, and the issue whose page it is is kept. Needs ComicInfo.swift 1.11.0.
- **`MetronError.noIssue(at:)`**: a Metron issue page whose issue couldn't be found.

## [0.1.1] - 2026-11-28

### Added

- **Live API tests**, run against the real Metron API when `METRON_TOKEN` is set and skipped when it isn't.

## [0.1.0] - 2026-11-26

### Added

- **`Metron`**, a `ComicInfo.MetadataSource` for [Metron](https://metron.cloud). `matches(for:)` finds the issue with the comic's number in every series whose name contains the comic's series, narrowed to its cover year when the comic has a year, ranked by series name then cover year. `issue(for:)` reads the picked issue into a `ComicInfo.Issue`: series, volume, title, cover year and month, publisher, imprint, summary, genres, credits by role, characters, teams, story arcs, and its Metron page.
- **`MetronError`**: an HTTP error status, such as 401 for a wrong token, or a match ID that isn't a Metron issue ID.
