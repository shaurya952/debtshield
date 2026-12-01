import SwiftUI
import AVKit

/// The short film about what the app does, played from the app bundle.
///
/// **Bundled, not streamed.** The whole promise is that nothing leaves the phone,
/// and a film that reaches out to a server the moment you tap it would quietly
/// contradict that — a request carries an IP address and a timestamp whatever the
/// server does with them. It also means the film works on a plane, in a waiting
/// room, and on a metered connection. The cost is about 4 MB of the download.
///
/// The narration is burned into the picture as captions, so the film still reads
/// with the sound off or the phone on silent.
struct IntroFilmView: View {

    /// The film in `Resources`. Named here once so the view and its availability
    /// check can never drift apart.
    static let resource = (name: "how-it-works", ext: "mp4")

    /// Whether the film actually shipped in this build. The call sites hide their
    /// entry points when it didn't, rather than offering a button that opens an
    /// apology.
    static var isAvailable: Bool { url != nil }

    static var url: URL? {
        Bundle.main.url(forResource: resource.name, withExtension: resource.ext)
    }

    @Environment(\.dismiss) private var dismiss

    @State private var player: AVPlayer?

    var body: some View {
        NavigationStack {
            Group {
                if let player {
                    VideoPlayer(player: player)
                        .ignoresSafeArea(edges: .bottom)
                        .accessibilityLabel("How Headroom works, a 37 second film")
                } else {
                    ContentUnavailableView(
                        "The film isn't in this build",
                        systemImage: "play.slash",
                        description: Text("Everything it shows is explained on this page.")
                    )
                }
            }
            .navigationTitle("How it works")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .onAppear(perform: start)
        .onDisappear(perform: stop)
    }

    private func start() {
        guard let url = Self.url else { return }
        // The film is narrated, so it should be audible even with the ring switch
        // on silent — that switch silences incidental sound, not something the
        // person deliberately pressed play on.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)

        let p = AVPlayer(url: url)
        player = p
        // Always plays, Reduce Motion included. That setting is about motion the
        // app starts on its own; here the person pressed "watch", so the film is
        // the thing they asked for — and holding it paused showed them a black
        // rectangle, because AVPlayer renders no frame until it prerolls.
        p.play()
    }

    private func stop() {
        player?.pause()
        player = nil
        // Hand the audio back, so whatever was playing before resumes.
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}

/// The row that opens the film. Used on the first-run landing and in How It Works,
/// so the two can't drift out of step.
struct WatchFilmButton: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Spacing.regular) {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Theme.brand)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Watch how it works")
                        .font(Theme.Typography.body.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("37 seconds · plays on your phone, nothing streamed")
                        .font(Theme.Typography.caption)
                        .foregroundStyle(Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
            }
            .frame(minHeight: Theme.minimumTapTarget)
            // `.plain` makes the hit area the drawn content, so the row needs a
            // shape of its own or the gaps between the pieces aren't tappable.
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Plays a short film about what the app does")
    }
}

#if DEBUG
#Preview {
    IntroFilmView()
}
#endif
