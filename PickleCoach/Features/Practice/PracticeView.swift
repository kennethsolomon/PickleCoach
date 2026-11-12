import SwiftData
import SwiftUI

struct PracticeView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case drills = "Drills"
        case quiz = "Rules Quiz"
        var id: String { rawValue }
    }

    @Environment(AppState.self) private var appState
    @State private var mode: Mode = .drills

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Mode", selection: $mode) {
                    ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding([.horizontal, .top])

                switch mode {
                case .drills: DrillLibraryList()
                case .quiz: QuizHomeView()
                }
            }
            .navigationTitle("Practice")
            .navigationDestination(for: Drill.self) { DrillDetailView(drill: $0) }
        }
    }
}

private struct DrillLibraryList: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        List {
            ForEach(appState.content.levels) { level in
                let drills = appState.content.drills(forLevel: level.id)
                if !drills.isEmpty {
                    Section("\(level.rating) · \(level.name)") {
                        ForEach(drills) { drill in
                            NavigationLink(value: drill) { DrillRow(drill: drill) }
                        }
                    }
                }
            }
        }
    }
}

struct DrillRow: View {
    let drill: Drill

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(drill.title).font(.body.weight(.medium))
            HStack(spacing: 10) {
                Label("\(drill.totalMinutes) min", systemImage: "clock")
                Label(drill.players, systemImage: "person.2")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            Text(drill.focus).font(.caption).foregroundStyle(.tint)
        }
    }
}

struct DrillDetailView: View {
    @Environment(\.modelContext) private var context
    @Query private var completed: [CompletedItem]
    @State private var timerModel: DrillTimerModel
    @State private var saveError: String?
    let drill: Drill

    init(drill: Drill) {
        self.drill = drill
        _timerModel = State(initialValue: DrillTimerModel(timer: drill.timer))
    }

    var body: some View {
        let store = ProgressStore(completedKeys: Set(completed.map(\.key)), context: context)
        let done = store.isDone(.drill, drill.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(drill.focus).font(.title3)
                HStack(spacing: 16) {
                    Label(drill.players, systemImage: "person.2")
                    Label("\(drill.timer.rounds) × \(Self.format(drill.timer.workSeconds))", systemImage: "repeat")
                    if drill.timer.restSeconds > 0 {
                        Label("\(Self.format(drill.timer.restSeconds)) rest", systemImage: "pause.circle")
                    }
                }
                .font(.footnote)
                .foregroundStyle(.secondary)

                if !drill.diagrams.isEmpty {
                    VStack(alignment: .leading, spacing: 14) {
                        Label("Position & form", systemImage: "figure.pickleball").font(.headline)
                        DiagramList(ids: drill.diagrams)
                    }
                }

                DrillTimerPanel(model: timerModel)

                VStack(alignment: .leading, spacing: 8) {
                    Label("Setup", systemImage: "mappin.and.ellipse").font(.headline)
                    Text(drill.setup)
                }
                VStack(alignment: .leading, spacing: 10) {
                    Label("Steps", systemImage: "list.number").font(.headline)
                    ForEach(Array(drill.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(index + 1).").bold()
                            Text(step)
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Label("Goal", systemImage: "target").font(.headline)
                    Text(drill.goal)
                }
                Button {
                    do {
                        try store.toggle(.drill, drill.id, existing: completed)
                    } catch {
                        saveError = error.localizedDescription
                    }
                } label: {
                    Label(done ? "Goal reached" : "I reached the goal", systemImage: done ? "checkmark.seal.fill" : "seal")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(done ? .green : .accentColor)
            }
            .padding()
        }
        .navigationTitle(drill.title)
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { timerModel.reset() }
        .alert("Couldn't save progress", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    static func format(_ seconds: Int) -> String {
        seconds >= 60 && seconds % 60 == 0 ? "\(seconds / 60) min" : seconds >= 60 ? "\(seconds / 60)m \(seconds % 60)s" : "\(seconds)s"
    }
}

private struct DrillTimerPanel: View {
    let model: DrillTimerModel

    var body: some View {
        VStack(spacing: 12) {
            Text(model.phaseTitle)
                .font(.headline)
                .foregroundStyle(model.isResting ? .orange : .accentColor)
            Text(Self.clock(model.remaining))
                .font(.system(size: 56, weight: .bold, design: .rounded).monospacedDigit())
                .contentTransition(.numericText())
            HStack(spacing: 12) {
                switch model.state {
                case .idle, .finished:
                    Button("Start", systemImage: "play.fill") { model.start() }
                        .buttonStyle(.borderedProminent)
                case .running:
                    Button("Pause", systemImage: "pause.fill") { model.pause() }
                        .buttonStyle(.bordered)
                    Button("Skip", systemImage: "forward.fill") { model.skipPhase() }
                        .buttonStyle(.bordered)
                case .paused:
                    Button("Resume", systemImage: "play.fill") { model.resume() }
                        .buttonStyle(.borderedProminent)
                    Button("Reset", systemImage: "arrow.counterclockwise") { model.reset() }
                        .buttonStyle(.bordered)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 16))
        .sensoryFeedback(.impact(weight: .heavy), trigger: model.phaseChangeCount)
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
