// The home screen widget's side in the tweak: what is playing written where the widget reads it (SGNowPlayingStore,
// LiveActivityShared.swift), and the widget asked to draw again. WidgetKit is Swift only, so NowPlayingWidget.m comes
// through this class. Reloads while Spotify plays do not count against the widget's budget.
import Foundation
import WidgetKit
import os

@available(iOS 17.0, *)
@objc(SGWidgetBridge)
public final class SGWidgetBridge: NSObject {
    private static let log = Logger(subsystem: "spotifyglass", category: "widget")

    @objc public static func update(title: String, artist: String, paused: Bool, artwork: Data?) {
        guard SGNowPlayingStore.defaults != nil else {
            log.notice("[spotifyglass] widget: no App Group suite, nothing written")
            return
        }
        SGNowPlayingStore.write(.init(title: title, artist: artist, paused: paused, updated: Date()), artwork: artwork)
        WidgetCenter.shared.reloadTimelines(ofKind: SGNowPlayingStore.kind)
    }
}
