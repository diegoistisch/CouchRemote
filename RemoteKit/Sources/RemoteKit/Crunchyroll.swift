import Foundation

/// Links auf Crunchyroll.
///
/// Die Crunchyroll-App für iOS übernimmt Links der Form `https://www.crunchyroll.com/series/<id>/…`
/// (auch mit Sprachkürzel davor, z. B. `/de/series/…`) als Universal Link: Sie öffnen direkt in der App.
/// Ältere Links wie `http://www.crunchyroll.com/one-piece` leitet Crunchyroll im Browser auf `/series/…` um,
/// öffnen aber nicht von selbst die App.
public enum Crunchyroll {
    /// Ist das ein Link auf crunchyroll.com (beliebige Seite)?
    public static func isCrunchyrollURL(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http",
              let host = url.host?.lowercased() else { return false }
        return host == "crunchyroll.com" || host.hasSuffix(".crunchyroll.com")
    }

    /// Link auf eine Serie, den die Crunchyroll-App direkt öffnet (`…/series/…`).
    public static func isSeriesLink(_ url: URL) -> Bool {
        isCrunchyrollURL(url) && url.pathComponents.contains("series")
    }

    /// Bereinigt einen Crunchyroll-Link: immer https und `www.crunchyroll.com`, ohne Tracking-Anhang.
    /// `nil`, wenn es kein Crunchyroll-Link ist.
    public static func normalized(_ url: URL) -> URL? {
        guard isCrunchyrollURL(url),
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        components.scheme = "https"
        if components.host?.lowercased() == "crunchyroll.com" { components.host = "www.crunchyroll.com" }
        components.query = nil
        components.fragment = nil
        components.port = nil
        components.user = nil
        components.password = nil
        return components.url
    }

    /// Liest einen eingefügten Text (z. B. „Teilen → Link kopieren“ in der Crunchyroll-App).
    /// Findet den Link auch mitten im Text. `nil`, wenn kein Crunchyroll-Link drin ist.
    public static func link(in text: String) -> URL? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 2000 else { return nil }
        let words = trimmed.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        for word in words {
            var candidate = word
            if !candidate.lowercased().hasPrefix("http") { candidate = "https://" + candidate }
            if let url = URL(string: candidate), let link = normalized(url) {
                return link
            }
        }
        return nil
    }

    /// Bester Crunchyroll-Link aus den externen Links von AniList: zuerst einer, der die App öffnet.
    public static func bestLink(from urls: [URL]) -> URL? {
        let links = urls.compactMap(normalized)
        return links.first(where: isSeriesLink) ?? links.first
    }

    /// Suche auf Crunchyroll (Notlösung ohne Link; öffnet im Browser, nicht in der App).
    public static func searchURL(for title: String) -> URL {
        var components = URLComponents(string: "https://www.crunchyroll.com/search")!
        components.queryItems = [URLQueryItem(name: "q", value: title)]
        return components.url!
    }
}

public extension AnimeEntry {
    /// Crunchyroll-Link: von Hand eingetragen, sonst von AniList. `nil`, wenn keiner bekannt ist.
    var crunchyrollLink: URL? {
        crunchyrollURL ?? aniList?.crunchyrollURL
    }
}
