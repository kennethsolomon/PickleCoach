import SwiftUI

/// Play / pause bar for a rule or lesson narration.
struct ListenBar: View {
    @Environment(AppState.self) private var appState
    let key: String
    let title: String
    @State private var audioError: String?

    private var narration: NarrationManifest.TopicNarration? { appState.content.narration.topics[key] }
    private var narrator: AudioNarrator { appState.narrator }

    var body: some View {
        if let narration {
            let active = narrator.isActive(key)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 12) {
                    Button {
                        toggle(narration)
                    } label: {
                        Label(active && narrator.isPlaying ? "Pause" : (active ? "Resume" : "Listen"),
                              systemImage: active && narrator.isPlaying ? "pause.fill" : "headphones")
                            .font(.subheadline.bold())
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityHint("Plays an audio explanation of \(title)")

                    TimelineView(.animation(minimumInterval: 0.25, paused: !(active && narrator.isPlaying))) { _ in
                        let elapsed = active ? narrator.currentTime : 0
                        HStack(spacing: 8) {
                            ProgressView(value: min(elapsed, narration.duration), total: narration.duration)
                            Text("\(Self.clock(elapsed)) / \(Self.clock(narration.duration))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }

                    if active {
                        Button("Stop", systemImage: "stop.fill") { narrator.stop() }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.bordered)
                    }
                }
                if let audioError {
                    Label(audioError, systemImage: "exclamationmark.triangle").font(.footnote).foregroundStyle(.red)
                }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 14))
            .onDisappear {
                if narrator.isActive(key) { narrator.stop() }
            }
        }
    }

    private func toggle(_ narration: NarrationManifest.TopicNarration) {
        if narrator.isActive(key) {
            narrator.isPlaying ? narrator.pause() : narrator.resume()
            return
        }
        do {
            try narrator.play(file: narration.file, owner: key)
            audioError = nil
        } catch {
            audioError = error.localizedDescription
        }
    }

    static func clock(_ seconds: Double) -> String {
        let s = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

/// Highlights its content while the matching narration segment is being spoken.
struct NarrationHighlight<Content: View>: View {
    @Environment(AppState.self) private var appState
    let key: String
    let kind: NarrationManifest.Segment.Kind
    let index: Int?
    @ViewBuilder let content: () -> Content

    var body: some View {
        let narrator = appState.narrator
        let active = narrator.isActive(key)
        TimelineView(.animation(minimumInterval: 0.2, paused: !(active && narrator.isPlaying))) { _ in
            let segment = active ? appState.content.narration.topics[key]?.activeSegment(at: narrator.currentTime) : nil
            let isCurrent = segment?.kind == kind && segment?.index == index
            content()
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(isCurrent ? Color.accentColor.opacity(0.18) : .clear, in: .rect(cornerRadius: 8))
                .animation(.easeInOut(duration: 0.25), value: isCurrent)
        }
    }
}
