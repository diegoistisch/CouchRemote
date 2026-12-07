import XCTest
@testable import RemoteKit

final class CrunchyrollTests: XCTestCase {
    func testSeriesLinks() {
        XCTAssertTrue(Crunchyroll.isSeriesLink(URL(string: "https://www.crunchyroll.com/series/GRMG8ZQZR/one-piece")!))
        XCTAssertTrue(Crunchyroll.isSeriesLink(URL(string: "https://www.crunchyroll.com/de/series/GRMG8ZQZR/one-piece")!))
        XCTAssertFalse(Crunchyroll.isSeriesLink(URL(string: "http://www.crunchyroll.com/one-piece")!))
        XCTAssertFalse(Crunchyroll.isSeriesLink(URL(string: "https://example.com/series/1")!))
        XCTAssertFalse(Crunchyroll.isCrunchyrollURL(URL(string: "https://notcrunchyroll.com/series/1")!))
    }

    func testLinkInPastedText() {
        XCTAssertEqual(Crunchyroll.link(in: "Schau dir Frieren an https://www.crunchyroll.com/series/GG5H5XQX4/frieren?share=1"),
                       URL(string: "https://www.crunchyroll.com/series/GG5H5XQX4/frieren"))
        XCTAssertEqual(Crunchyroll.link(in: " crunchyroll.com/series/GG5H5XQX4 "),
                       URL(string: "https://www.crunchyroll.com/series/GG5H5XQX4"))
        XCTAssertNil(Crunchyroll.link(in: "https://anilist.co/anime/1"))
        XCTAssertNil(Crunchyroll.link(in: ""))
    }

    func testBestLinkPrefersSeries() {
        let links = [URL(string: "http://www.crunchyroll.com/one-piece")!,
                     URL(string: "https://www.crunchyroll.com/series/GRMG8ZQZR/one-piece")!]
        XCTAssertEqual(Crunchyroll.bestLink(from: links), links[1])
        XCTAssertEqual(Crunchyroll.bestLink(from: [links[0]]), URL(string: "https://www.crunchyroll.com/one-piece"))
        XCTAssertNil(Crunchyroll.bestLink(from: []))
    }

    func testManualLinkWinsAndIsValidated() {
        var entry = AnimeEntry(title: "Frieren", currentEpisode: 1, totalEpisodes: 12, weekday: 6, hour: 17, minute: 0,
                               aniList: AniListInfo(id: 1, status: "RELEASING",
                                                    crunchyrollURL: URL(string: "https://www.crunchyroll.com/series/A")))
        XCTAssertEqual(entry.crunchyrollLink, URL(string: "https://www.crunchyroll.com/series/A"))
        entry.crunchyrollURL = URL(string: "https://www.crunchyroll.com/series/B")
        XCTAssertEqual(entry.crunchyrollLink, URL(string: "https://www.crunchyroll.com/series/B"))
        XCTAssertTrue(entry.isValid)
        entry.crunchyrollURL = URL(string: "https://evil.example/series/B")
        XCTAssertFalse(entry.isValid)
    }

    func testSearchURL() {
        XCTAssertEqual(Crunchyroll.searchURL(for: "Kaiju No. 8").absoluteString,
                       "https://www.crunchyroll.com/search?q=Kaiju%20No.%208")
    }
}
