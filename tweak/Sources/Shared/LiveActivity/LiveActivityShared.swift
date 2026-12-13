import ActivityKit
import AppIntents
import Foundation

@available(iOS 16.1, *)
struct SGLyricsAttributes: ActivityAttributes {
    // Which of the three the activity shows, SGLiveActivityView's values.
    enum View: Int, Codable, Hashable {
        case lyrics, queue, panel
    }

    // The control menu's tabs.
    enum Tab: Int, Codable, Hashable, CaseIterable {
        case controls, queue, timer
    }

    struct Track: Codable, Hashable {
        var title: String
        var artist: String
        // What a tap on the track asks the player for.
        var uri: String
    }

    struct ContentState: Codable, Hashable {
        var view: View
        var paused: Bool
        // Lyrics: the line being sung and the one after it.
        var line: String
        var nextLine: String
        // Queue, and the control menu's queue tab: the tracks up next.
        var tracks: [Track]
        // The control menu.
        var tab: Tab
        var title: String
        var artist: String
        var shuffle: Bool
        var repeatMode: Int   // 0 off, 1 the playlist or album, 2 the track
        var timerEnd: Date?   // the sleep timer's end, nil when none is set
        var timerEndOfTrack: Bool
    }
}

// LiveActivityIntents run in the app's process, where the tweak acts on these notifications.
let SGLiveActivityPlayNotification = Notification.Name("SGLiveActivityPlay")
let SGLiveActivityActionNotification = Notification.Name("SGLiveActivityAction")

@available(iOS 17.0, *)
struct SGPlayQueuedTrackIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Play a track up next"
    static let isDiscoverable = false

    @Parameter(title: "Track")
    var uri: String

    init() {}

    init(_ uri: String) {
        self.uri = uri
    }

    func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: SGLiveActivityPlayNotification, object: uri)
        return .result()
    }
}

// A control menu action: tab:N, toggle, previous, next, shuffle, repeat, timer:15|30|60|track|add|cancel.
@available(iOS 17.0, *)
struct SGLiveActivityActionIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Control menu action"
    static let isDiscoverable = false

    @Parameter(title: "Action")
    var action: String

    init() {}

    init(_ action: String) {
        self.action = action
    }

    func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: SGLiveActivityActionNotification, object: action)
        return .result()
    }
}

// Vesper's home screen widget (extension/LiveActivity/VesperWidget.swift): what is playing, written by the tweak
// (WidgetBridge.swift) into an App Group suite and read by the widget. The group is not one the re-signed app has: the
// App Group shim (extension/AppGroups) maps it, in Spotify and in this extension, onto one the signature does have.
enum SGNowPlayingStore {
    static let suite = "group.com.spotify.client.vesper"
    static let kind = "VesperNowPlaying"
    static let artworkFile = "vesper-now-playing.jpg"

    struct Track {
        var title: String
        var artist: String
        var paused: Bool
        var updated: Date
    }

    static var defaults: UserDefaults? { UserDefaults(suiteName: suite) }

    static var artworkURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suite)?.appendingPathComponent(artworkFile)
    }

    static func read() -> Track? {
        guard let store = defaults, let title = store.string(forKey: "title"), !title.isEmpty else { return nil }
        return Track(title: title, artist: store.string(forKey: "artist") ?? "", paused: store.bool(forKey: "paused"),
                     updated: store.object(forKey: "updated") as? Date ?? .distantPast)
    }

    static func write(_ track: Track, artwork: Data?) {
        guard let store = defaults else { return }
        store.set(track.title, forKey: "title")
        store.set(track.artist, forKey: "artist")
        store.set(track.paused, forKey: "paused")
        store.set(track.updated, forKey: "updated")
        if let artwork, let url = artworkURL { try? artwork.write(to: url, options: .atomic) }
    }
}
