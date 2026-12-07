import RemoteKit
import SwiftUI
import UIKit

/// Öffnet einen Anime in der Crunchyroll-App.
///
/// Crunchyroll-Links der Form `…/series/…` sind Universal Links der Crunchyroll-App. Ist die App installiert,
/// öffnet iOS sie direkt auf der Serie, sonst geht der Link in Safari auf.
@MainActor
enum CrunchyrollOpener {
    static func open(_ entry: AnimeEntry) async {
        guard let link = entry.crunchyrollLink else {
            // Kein Link bekannt: wenigstens die Suche auf Crunchyroll (Browser).
            await UIApplication.shared.open(Crunchyroll.searchURL(for: entry.title))
            return
        }
        var target = link
        // Alte AniList-Links (crunchyroll.com/one-piece) öffnen die App nicht; Crunchyroll leitet sie aber
        // auf /series/… um. Das Ziel holen wir kurz selbst.
        if !Crunchyroll.isSeriesLink(link), let resolved = await resolve(link) {
            target = resolved
        }
        if await UIApplication.shared.open(target, options: [.universalLinksOnly: true]) { return }
        // App nicht installiert (oder Link ohne App-Zuordnung): im Browser öffnen.
        await UIApplication.shared.open(target)
    }

    /// Folgt den Weiterleitungen eines alten Links bis zur Serien-Seite.
    private static func resolve(_ url: URL) async -> URL? {
        var request = URLRequest(url: url, timeoutInterval: 6)
        request.httpMethod = "HEAD"
        // Auch bei einer Fehlerseite am Ende (z. B. Bot-Schutz) steht die Zieladresse in `response.url`.
        guard let (_, response) = try? await URLSession.shared.data(for: request),
              let final = response.url, Crunchyroll.isSeriesLink(final) else { return nil }
        return Crunchyroll.normalized(final)
    }
}

/// Abschnitt „Crunchyroll“ für die Anime-Details: öffnen, Link einfügen oder entfernen.
struct CrunchyrollSection: View {
    let entry: AnimeEntry
    /// Neuer, von Hand eingefügter Link (`nil` = eigenen Link entfernen).
    let onChangeLink: (URL?) -> Void

    @State private var pasteError = false

    var body: some View {
        Section {
            Button {
                Task { await CrunchyrollOpener.open(entry) }
            } label: {
                Label(entry.crunchyrollLink != nil ? "In Crunchyroll öffnen" : "Auf Crunchyroll suchen",
                      systemImage: entry.crunchyrollLink != nil ? "play.rectangle.fill" : "magnifyingglass")
                    .foregroundStyle(.orange)
            }

            PasteButton(payloadType: String.self) { strings in
                let link = strings.lazy.compactMap(Crunchyroll.link(in:)).first
                Task { @MainActor in
                    if let link {
                        pasteError = false
                        onChangeLink(link)
                    } else {
                        pasteError = true
                    }
                }
            }
            .labelStyle(.titleAndIcon)

            if entry.crunchyrollURL != nil {
                Button("Eigenen Link entfernen", role: .destructive) {
                    onChangeLink(nil)
                }
            }
        } header: {
            Text("Crunchyroll")
        } footer: {
            Text(footer)
        }
    }

    private var footer: String {
        if pasteError {
            return "In der Zwischenablage ist kein Crunchyroll-Link. In der Crunchyroll-App: Serie öffnen → Teilen → Link kopieren."
        }
        if entry.crunchyrollURL != nil {
            return "Öffnet deinen eingefügten Link direkt in der Crunchyroll-App."
        }
        if entry.crunchyrollLink != nil {
            return "Link von AniList. Öffnet direkt in der Crunchyroll-App. Stimmt er nicht, kopier in der Crunchyroll-App den Link der Serie (Teilen → Link kopieren) und füg ihn hier ein."
        }
        return "Für diesen Anime kennt AniList keinen Crunchyroll-Link. Kopier ihn in der Crunchyroll-App (Serie → Teilen → Link kopieren) und füg ihn hier ein, dann öffnet der Knopf die Serie direkt in der App."
    }
}
