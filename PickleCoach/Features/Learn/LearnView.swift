import SwiftData
import SwiftUI

struct ProgressStore {
    let completedKeys: Set<String>
    let context: ModelContext

    func isDone(_ kind: CompletedItem.Kind, _ id: String) -> Bool {
        completedKeys.contains(CompletedItem.key(kind: kind, itemId: id))
    }

    func toggle(_ kind: CompletedItem.Kind, _ id: String, existing: [CompletedItem]) throws {
        let key = CompletedItem.key(kind: kind, itemId: id)
        if let item = existing.first(where: { $0.key == key }) {
            context.delete(item)
        } else {
            context.insert(CompletedItem(kind: kind, itemId: id))
        }
        try context.save()
    }
}

struct LearnView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var context
    @Query private var completed: [CompletedItem]

    var body: some View {
        let keys = Set(completed.map(\.key))
        let levels = appState.content.levels
        let currentLevelId = levels.first { level in
            !level.skills.allSatisfy { keys.contains(CompletedItem.key(kind: .skill, itemId: $0.id)) }
        }?.id

        NavigationStack {
            List {
                Section {
                    Text("Work up the ladder from 2.0 to 5.0+. Check off each skill as you master it, and use the lessons and drills to build it.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(levels) { level in
                    let done = level.skills.filter { keys.contains(CompletedItem.key(kind: .skill, itemId: $0.id)) }.count
                    NavigationLink(value: level) {
                        LevelRow(level: level, done: done, isCurrent: level.id == currentLevelId)
                    }
                }
            }
            .navigationTitle("Learn")
            .navigationDestination(for: SkillLevel.self) { LevelDetailView(level: $0) }
            .navigationDestination(for: Lesson.self) { LessonDetailView(lesson: $0) }
            .navigationDestination(for: Drill.self) { DrillDetailView(drill: $0) }
        }
    }
}

private struct LevelRow: View {
    let level: SkillLevel
    let done: Int
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: 14) {
            Text(level.rating)
                .font(.title3.monospacedDigit().bold())
                .frame(width: 56, height: 56)
                .background(done == level.skills.count ? Color.green.opacity(0.25) : Color.accentColor.opacity(0.15), in: .circle)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(level.name).font(.headline)
                    if isCurrent {
                        Text("YOU ARE HERE")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Color.accentColor, in: .capsule)
                            .foregroundStyle(.white)
                    }
                }
                ProgressView(value: Double(done), total: Double(level.skills.count))
                Text("\(done) of \(level.skills.count) skills").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct LevelDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var context
    @Query private var completed: [CompletedItem]
    @State private var saveError: String?
    let level: SkillLevel

    var body: some View {
        let store = ProgressStore(completedKeys: Set(completed.map(\.key)), context: context)
        List {
            Section { Text(level.summary) }
            Section("Skill checklist") {
                ForEach(level.skills) { skill in
                    Button {
                        toggle(store, skill.id)
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: store.isDone(.skill, skill.id) ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(store.isDone(.skill, skill.id) ? .green : .secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(skill.title).font(.body.weight(.medium)).foregroundStyle(.primary)
                                Text(skill.detail).font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                    }
                    .accessibilityAddTraits(store.isDone(.skill, skill.id) ? .isSelected : [])
                }
            }
            let lessons = appState.content.lessons(forLevel: level.id)
            if !lessons.isEmpty {
                Section("Lessons") {
                    ForEach(lessons) { lesson in
                        NavigationLink(value: lesson) {
                            LessonRow(lesson: lesson, done: store.isDone(.lesson, lesson.id))
                        }
                    }
                }
            }
            let drills = appState.content.drills(forLevel: level.id)
            if !drills.isEmpty {
                Section("Drills") {
                    ForEach(drills) { drill in
                        NavigationLink(value: drill) { DrillRow(drill: drill) }
                    }
                }
            }
        }
        .navigationTitle("\(level.rating) · \(level.name)")
        .alert("Couldn't save progress", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    private func toggle(_ store: ProgressStore, _ id: String) {
        do {
            try store.toggle(.skill, id, existing: completed)
        } catch {
            saveError = error.localizedDescription
        }
    }
}

struct LessonRow: View {
    let lesson: Lesson
    let done: Bool

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.title).font(.body.weight(.medium))
                Text(lesson.category).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !lesson.diagrams.isEmpty {
                Image(systemName: "play.rectangle").foregroundStyle(.tint).accessibilityLabel("Has animation")
            }
            if done {
                Image(systemName: "checkmark.seal.fill").foregroundStyle(.green).accessibilityLabel("Learned")
            }
        }
    }
}

struct LessonDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var context
    @Query private var completed: [CompletedItem]
    @State private var saveError: String?
    let lesson: Lesson

    var body: some View {
        let store = ProgressStore(completedKeys: Set(completed.map(\.key)), context: context)
        let done = store.isDone(.lesson, lesson.id)
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Text(lesson.category.uppercased()).font(.caption.bold()).foregroundStyle(.tint)
                    if let level = appState.content.level(id: lesson.levelId) {
                        Text("· \(level.rating) \(level.name)").font(.caption).foregroundStyle(.secondary)
                    }
                }
                ListenBar(key: narrationKey, title: lesson.title)
                NarrationHighlight(key: narrationKey, kind: .summary, index: nil) {
                    Text(lesson.summary).font(.title3)
                }

                DiagramList(ids: lesson.diagrams)

                section("How to do it", symbol: "list.number") {
                    ForEach(Array(lesson.steps.enumerated()), id: \.offset) { index, step in
                        NarrationHighlight(key: narrationKey, kind: .step, index: index) {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text("\(index + 1)")
                                    .font(.caption.bold())
                                    .frame(width: 22, height: 22)
                                    .background(Color.accentColor.opacity(0.2), in: .circle)
                                Text(step)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                section("Coaching cues", symbol: "quote.bubble") {
                    ForEach(lesson.cues, id: \.self) { Text("“\($0)”").italic() }
                }
                section("Common mistakes", symbol: "exclamationmark.triangle") {
                    ForEach(Array(lesson.mistakes.enumerated()), id: \.offset) { index, mistake in
                        NarrationHighlight(key: narrationKey, kind: .mistake, index: index) {
                            Label(mistake, systemImage: "xmark")
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                let drills = lesson.drillIds.compactMap { appState.content.drill(id: $0) }
                if !drills.isEmpty {
                    section("Practice it", symbol: "stopwatch") {
                        ForEach(drills) { drill in
                            NavigationLink(value: drill) { DrillRow(drill: drill) }
                                .buttonStyle(.plain)
                        }
                    }
                }
                Button {
                    do {
                        try store.toggle(.lesson, lesson.id, existing: completed)
                    } catch {
                        saveError = error.localizedDescription
                    }
                } label: {
                    Label(done ? "Learned" : "Mark as learned", systemImage: done ? "checkmark.seal.fill" : "seal")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(done ? .green : .accentColor)
            }
            .padding()
        }
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Couldn't save progress", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(saveError ?? "")
        }
    }

    private var narrationKey: String { NarrationManifest.lessonKey(lesson.id) }

    private func section<Content: View>(_ title: String, symbol: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol).font(.headline)
            content()
        }
    }
}
