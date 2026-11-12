import SwiftUI

struct DiagramPlayerView: View {
    let diagram: Diagram

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPlaying = true
    @State private var speed = 1.0
    @State private var anchorDate = Date.now
    @State private var anchorTime = 0.0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TimelineView(.animation(paused: !isPlaying)) { context in
                let time = currentTime(at: context.date)
                VStack(alignment: .leading, spacing: 8) {
                    Canvas { ctx, size in
                        DiagramRenderer(diagram: diagram, time: time).draw(in: &ctx, size: size)
                    }
                    .aspectRatio(diagram.stage.aspectRatio, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityLabel("Animated diagram: \(diagram.title)")
                    .accessibilityValue(diagram.caption(at: time) ?? "")

                    Text(diagram.caption(at: time) ?? " ")
                        .font(.callout)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
                        .animation(.easeInOut(duration: 0.2), value: diagram.caption(at: time))

                    controls(time: time)
                }
            }
        }
        .onAppear {
            if reduceMotion { isPlaying = false }
            anchorDate = .now
        }
    }

    private func controls(time: Double) -> some View {
        HStack(spacing: 14) {
            Button {
                togglePlay(currentTime: time)
            } label: {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel(isPlaying ? "Pause" : "Play")

            Slider(value: Binding(
                get: { time },
                set: { newValue in
                    isPlaying = false
                    anchorTime = newValue
                }
            ), in: 0...diagram.duration)
            .accessibilityLabel("Animation position")

            Button {
                setSpeed(speed == 1 ? 0.5 : 1, currentTime: time)
            } label: {
                Text(speed == 1 ? "1x" : "½x")
                    .font(.footnote.monospacedDigit().bold())
                    .frame(width: 30, height: 28)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Playback speed \(speed == 1 ? "normal" : "half")")
        }
    }

    private func currentTime(at date: Date) -> Double {
        guard isPlaying else { return anchorTime }
        let elapsed = anchorTime + date.timeIntervalSince(anchorDate) * speed
        return elapsed.truncatingRemainder(dividingBy: diagram.duration)
    }

    private func togglePlay(currentTime: Double) {
        anchorTime = currentTime
        anchorDate = .now
        isPlaying.toggle()
    }

    private func setSpeed(_ newSpeed: Double, currentTime: Double) {
        anchorTime = currentTime
        anchorDate = .now
        speed = newSpeed
    }
}

struct DiagramList: View {
    let ids: [String]

    var body: some View {
        ForEach(ids, id: \.self) { id in
            if let diagram = DiagramLibrary.diagram(id: id) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(diagram.title).font(.headline)
                    DiagramPlayerView(diagram: diagram)
                }
            }
        }
    }
}
