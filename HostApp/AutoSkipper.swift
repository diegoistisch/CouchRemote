import Foundation

/// „Opening automatisch überspringen“: schaut im Sekundentakt, ob der Überspringen-Knopf
/// gerade zu sehen ist, und drückt ihn dann (siehe `SkipButtonPresser.pressIfVisible`).
///
/// Crunchyroll blendet den Knopf zu Beginn des Openings ein paar Sekunden lang von selbst ein,
/// das reicht. Die Maus wird dafür nicht bewegt, sonst stünden die Player-Bedienelemente dauernd da.
final class AutoSkipper: @unchecked Sendable {
    private static let interval: DispatchTimeInterval = .seconds(1)
    /// Nach einem Treffer so lange Pause, damit derselbe Knopf nicht mehrfach gedrückt wird.
    private static let cooldown: TimeInterval = 10

    private let queue: DispatchQueue
    private let onPressed: (String) -> Void
    private var timer: DispatchSourceTimer? // nur auf `queue`
    private var pausedUntil = Date.distantPast // nur auf `queue`
    private let enabled = Locked(false)

    init(queue: DispatchQueue, onPressed: @escaping (String) -> Void) {
        self.queue = queue
        self.onPressed = onPressed
    }

    var isEnabled: Bool {
        get { enabled.get() }
        set {
            enabled.set(newValue)
            queue.async { newValue ? self.start() : self.stop() }
        }
    }

    private func start() {
        guard timer == nil else { return }
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + Self.interval, repeating: Self.interval, leeway: .milliseconds(200))
        timer.setEventHandler { [weak self] in self?.tick() }
        timer.resume()
        self.timer = timer
    }

    private func stop() {
        timer?.cancel()
        timer = nil
    }

    private func tick() {
        guard enabled.get(), Date() >= pausedUntil else { return }
        switch SkipButtonPresser.pressIfVisible() {
        case .pressed(let label):
            pausedUntil = Date().addingTimeInterval(Self.cooldown)
            NSLog("CouchHost: „\(label)“ automatisch gedrückt")
            onPressed(label)
        case .notAllowed:
            pausedUntil = Date().addingTimeInterval(30) // nicht jede Sekunde dieselbe Fehlermeldung
        case .notFound:
            break
        }
    }
}
