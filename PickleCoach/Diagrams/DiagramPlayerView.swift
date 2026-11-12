import SwiftUI

struct DiagramPlayerView: View {
    let diagram: Diagram
    let narration: NarrationManifest.DiagramNarration?

    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPlaying = true
    @State private var speed = 1.0
    @State private var anchorDate = Date.now
    @State private var anchorTime = 0.0
    @State private var audioError: String?
    @State private var stoppingManually = false

    private var ownerId: String { "diagram:\(diagram.id)" }
    private var narrator: AudioNarrator { appState.narrator }
    private var isNarrating: Bool { narrator.isActive(ownerId) }
    private var isRunning: Bool { isNarrating ? narrator.isPlaying : isPlaying }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TimelineView(.animation(paused: !isRunning)) { context in
                let time = currentTime(at: context.date)
                VStack(alignment: .leading, spacing: 8) {
                    Canvas { ctx, size in
                        DiagramRenderer(diagram: diagram, time: time).draw(in: &ctx, size: size)
                    }
                    .aspectRatio(diagram.stage.aspectRatio, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(alignment: .topTrailing) {
                        if isNarrating {
                            Label("Narrating", systemImage: "waveform")
                                .font(.caption2.bold())
                                .padding(.horizontal, 8).padding(.vertical, 4)
                                .background(.black.opacity(0.6), in: .capsule)
                                .foregroundStyle(.white)
                                .padding(8)
                                .symbolEffect(.variableColor.iterative, isActive: narrator.isPlaying)
                        }
                    }
                    .accessibilityLabel("Animated diagram: \(diagram.title)")
                    .accessibilityValue(diagram.caption(at: time) ?? "")

                    Text(diagram.caption(at: time) ?? " ")
                        .font(.callout)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
                        .animation(.easeInOut(duration: 0.2), value: diagram.caption(at: time))

                    controls(time: time)
                }
            }
            if let audioError {
                Label(audioError, systemImage: "exclamationmark.triangle")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
        .onAppear {
            if reduceMotion { isPlaying = false }
            anchorDate = .now
        }
        .onChange(of: narrator.ownerId) { old, new in
            guard old == ownerId, new != ownerId else { return }
            if stoppingManually {
                stoppingManually = false
            } else {
                anchorTime = 0
                anchorDate = .now
                isPlaying = false
            }
        }
        .onDisappear {
            if isNarrating { narrator.stop() }
        }
    }

    private func controls(time: Double) -> some View {
        HStack(spacing: 12) {
            Button {
                togglePlay(currentTime: time)
            } label: {
                Image(systemName: isRunning ? "pause.fill" : "play.fill")
                    .frame(width: 26, height: 28)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(isRunning ? "Pause" : "Play")

            Slider(value: Binding(
                get: { time },
                set: { newValue in
                    if isNarrating {
                        stoppingManually = true
                        narrator.stop()
                    }
                    isPlaying = false
                    anchorTime = newValue
                }
            ), in: 0...diagram.duration)
            .accessibilityLabel("Animation position")

            if narration != nil {
                Button {
                    toggleNarration(currentTime: time)
                } label: {
                    Image(systemName: isNarrating ? "speaker.wave.2.fill" : "speaker.slash")
                        .frame(width: 26, height: 28)
                }
                .buttonStyle(.bordered)
                .tint(isNarrating ? .accentColor : .secondary)
                .accessibilityLabel(isNarrating ? "Turn narration off" : "Play with narration")
            }

            Button {
                setSpeed(speed == 1 ? 0.5 : 1, currentTime: time)
            } label: {
                Text(speed == 1 ? "1x" : "½x")
                    .font(.footnote.monospacedDigit().bold())
                    .frame(width: 26, height: 28)
            }
            .buttonStyle(.bordered)
            .disabled(isNarrating)
            .accessibilityLabel("Playback speed \(speed == 1 ? "normal" : "half")")
        }
    }

    private func currentTime(at date: Date) -> Double {
        if isNarrating, let narration {
            return narration.diagramTime(atAudio: narrator.currentTime)
        }
        guard isPlaying else { return anchorTime }
        let elapsed = anchorTime + date.timeIntervalSince(anchorDate) * speed
        return elapsed.truncatingRemainder(dividingBy: diagram.duration)
    }

    private func togglePlay(currentTime: Double) {
        if isNarrating {
            narrator.isPlaying ? narrator.pause() : narrator.resume()
            return
        }
        anchorTime = currentTime
        anchorDate = .now
        isPlaying.toggle()
    }

    private func toggleNarration(currentTime: Double) {
        guard let narration else { return }
        if isNarrating {
            stoppingManually = true
            narrator.stop()
            anchorTime = currentTime
            anchorDate = .now
            isPlaying = true
            return
        }
        do {
            try narrator.play(file: narration.file, owner: ownerId)
            audioError = nil
        } catch {
            audioError = error.localizedDescription
        }
    }

    private func setSpeed(_ newSpeed: Double, currentTime: Double) {
        anchorTime = currentTime
        anchorDate = .now
        speed = newSpeed
    }
}

struct DiagramList: View {
    @Environment(AppState.self) private var appState
    let ids: [String]

    var body: some View {
        ForEach(ids, id: \.self) { id in
            if let diagram = DiagramLibrary.diagram(id: id) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(diagram.title).font(.headline)
                    DiagramPlayerView(diagram: diagram, narration: appState.content.narration.diagrams[id])
                }
            }
        }
    }
}
