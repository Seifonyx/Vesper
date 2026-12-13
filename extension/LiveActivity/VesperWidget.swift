// Vesper's home screen widget (the owner, 13 December 2026): what is playing, with Vesper's mark and starlight controls.
// Small: the cover, the title and the artist, play and next. Medium: the cover large at the left, the same beside it with
// previous, play and next. On the Lock Screen: the mark, the title and the artist. Its buttons are the Live Activity's
// intents (SGLiveActivityActionIntent), which run inside Spotify. What it shows is written by the tweak
// (tweak/Sources/Shared/LiveActivity/WidgetBridge.swift) into SGNowPlayingStore; with nothing there yet it says so and
// opens Spotify. Built with the Live Activity by scripts/build-extension.sh.
import AppIntents
import SwiftUI
import WidgetKit

struct VesperEntry: TimelineEntry {
    let date: Date
    let track: SGNowPlayingStore.Track?
    let artwork: UIImage?
}

struct VesperProvider: TimelineProvider {
    func placeholder(in context: Context) -> VesperEntry {
        VesperEntry(date: Date(), track: .init(title: "Evening Star", artist: "Vesper", paused: true, updated: Date()), artwork: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (VesperEntry) -> Void) {
        completion(context.isPreview && SGNowPlayingStore.read() == nil ? placeholder(in: context) : entry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VesperEntry>) -> Void) {
        // The tweak asks for a new timeline on every change; nothing to schedule.
        completion(Timeline(entries: [entry()], policy: .never))
    }

    private func entry() -> VesperEntry {
        var artwork: UIImage?
        if let url = SGNowPlayingStore.artworkURL, let data = try? Data(contentsOf: url) { artwork = UIImage(data: data) }
        return VesperEntry(date: Date(), track: SGNowPlayingStore.read(), artwork: artwork)
    }
}

private struct Cover: View {
    let image: UIImage?
    let radius: CGFloat

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().aspectRatio(contentMode: .fill)
            } else {
                ZStack {
                    LinearGradient(colors: [Color(white: 0.16), Color(white: 0.08)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    VesperMark().fill(Color.white.opacity(0.22)).frame(width: 28, height: 28 / VesperMark.aspect)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
    }
}

private struct ControlButton: View {
    let symbol: String
    let action: String
    let size: CGFloat
    var lit = false

    var body: some View {
        Button(intent: SGLiveActivityActionIntent(action)) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(lit ? vesperStarlight : Color.white)
                .frame(width: size * 2, height: size * 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

private struct Titles: View {
    let track: SGNowPlayingStore.Track?
    let titleSize: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(track?.title ?? "Nothing playing")
                .font(.system(size: titleSize, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(2)
            Text(track.map { $0.artist } ?? "Open Spotify and play")
                .font(.system(size: titleSize - 2))
                .foregroundStyle(Color.white.opacity(0.6))
                .lineLimit(1)
        }
    }
}

private struct Mark: View {
    let playing: Bool
    var height: CGFloat = 11

    var body: some View {
        VesperMark()
            .fill(playing ? vesperStarlight : Color.white.opacity(0.4))
            .frame(width: height * VesperMark.aspect, height: height)
            .accessibilityHidden(true)
    }
}

struct VesperWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: VesperEntry

    private var playing: Bool { entry.track.map { !$0.paused } ?? false }
    private var toggleSymbol: String { playing ? "pause.fill" : "play.fill" }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            HStack(alignment: .center, spacing: 6) {
                Mark(playing: playing, height: 10)
                Titles(track: entry.track, titleSize: 14)
            }
        case .systemMedium:
            HStack(spacing: 14) {
                Cover(image: entry.artwork, radius: 14)
                    .frame(width: 128, height: 128)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        Mark(playing: playing)
                        Text(entry.track == nil ? "Vesper" : playing ? "Playing" : "Paused")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(playing ? vesperStarlight : Color.white.opacity(0.5))
                    }
                    Spacer(minLength: 6)
                    Titles(track: entry.track, titleSize: 16)
                    Spacer(minLength: 6)
                    if entry.track != nil {
                        HStack(spacing: 4) {
                            ControlButton(symbol: "backward.fill", action: "previous", size: 15)
                            ControlButton(symbol: toggleSymbol, action: "toggle", size: 19, lit: playing)
                            ControlButton(symbol: "forward.fill", action: "next", size: 15)
                        }
                        .offset(x: -9)
                    }
                }
                Spacer(minLength: 0)
            }
        default:
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Cover(image: entry.artwork, radius: 10)
                        .frame(width: 58, height: 58)
                    Spacer(minLength: 0)
                    Mark(playing: playing)
                }
                Spacer(minLength: 6)
                Titles(track: entry.track, titleSize: 14)
                if entry.track != nil {
                    HStack(spacing: 0) {
                        ControlButton(symbol: toggleSymbol, action: "toggle", size: 15, lit: playing)
                        ControlButton(symbol: "forward.fill", action: "next", size: 13)
                        Spacer(minLength: 0)
                    }
                    .offset(x: -8)
                }
            }
        }
    }
}

struct VesperNowPlayingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SGNowPlayingStore.kind, provider: VesperProvider()) { entry in
            VesperWidgetView(entry: entry)
                .containerBackground(Color.black, for: .widget)
                .widgetURL(URL(string: "spotify:"))
        }
        .configurationDisplayName("Vesper")
        .description("What's playing, with play, previous and next.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}
