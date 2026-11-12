import SwiftUI

struct RulesView: View {
    @Environment(AppState.self) private var appState
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty {
                    ForEach(appState.content.ruleCategories) { category in
                        Section {
                            ForEach(category.topics) { topic in
                                NavigationLink(value: topic) { RuleRow(topic: topic) }
                            }
                        } header: {
                            Label(category.title, systemImage: category.symbol)
                        }
                    }
                } else {
                    let results = filteredTopics
                    if results.isEmpty {
                        ContentUnavailableView.search(text: query)
                    }
                    ForEach(results) { topic in
                        NavigationLink(value: topic) { RuleRow(topic: topic) }
                    }
                }
            }
            .navigationTitle("Rules")
            .searchable(text: $query, prompt: "Search rules (e.g. kitchen, serve)")
            .navigationDestination(for: RuleTopic.self) { RuleDetailView(topic: $0) }
            .safeAreaInset(edge: .bottom) {
                Text("Based on the 2026 USA Pickleball Official Rulebook, explained in plain language.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .padding(6)
                    .frame(maxWidth: .infinity)
                    .background(.bar)
            }
        }
    }

    private var filteredTopics: [RuleTopic] {
        let ranked = appState.ruleIndex.search(query, limit: 12)
        let lowered = query.lowercased()
        let titleMatches = appState.content.allRuleTopics.filter { $0.title.lowercased().contains(lowered) }
        var seen = Set<String>()
        return (titleMatches + ranked.compactMap { appState.content.ruleTopic(id: $0.document.id) })
            .filter { seen.insert($0.id).inserted }
    }
}

private struct RuleRow: View {
    let topic: RuleTopic

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(topic.title).font(.body.weight(.medium))
                if topic.diagram != nil {
                    Image(systemName: "play.rectangle").foregroundStyle(.tint).font(.caption)
                }
            }
            Text(topic.refLabel).font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct RuleDetailView: View {
    @Environment(AppState.self) private var appState
    let topic: RuleTopic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(topic.refLabel)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tint)
                ListenBar(key: narrationKey, title: topic.title)
                NarrationHighlight(key: narrationKey, kind: .summary, index: nil) {
                    Text(topic.summary)
                        .font(.title3)
                }
                if let diagramId = topic.diagram {
                    DiagramList(ids: [diagramId])
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text("Key points").font(.headline)
                    ForEach(Array(topic.points.enumerated()), id: \.offset) { index, point in
                        NarrationHighlight(key: narrationKey, kind: .point, index: index) {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Image(systemName: "circle.fill").font(.system(size: 6)).foregroundStyle(.tint)
                                Text(point)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
                relatedQuiz
            }
            .padding()
        }
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var narrationKey: String { NarrationManifest.ruleKey(topic.id) }

    @ViewBuilder
    private var relatedQuiz: some View {
        let questions = appState.content.quiz.filter { $0.ruleTopicId == topic.id }
        if !questions.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Test yourself").font(.headline)
                ForEach(questions) { QuickQuestionCard(question: $0) }
            }
        }
    }
}

private struct QuickQuestionCard: View {
    let question: QuizQuestion
    @State private var selected: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(question.question).font(.subheadline.weight(.semibold))
            ForEach(Array(question.options.enumerated()), id: \.offset) { index, option in
                Button {
                    selected = index
                } label: {
                    HStack {
                        Text(option)
                        Spacer()
                        if let selected, index == question.answerIndex {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                .accessibilityLabel(selected == index ? "Correct" : "Correct answer")
                        } else if selected == index {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                                .accessibilityLabel("Incorrect")
                        }
                    }
                    .font(.subheadline)
                }
                .buttonStyle(.bordered)
                .disabled(selected != nil)
            }
            if selected != nil {
                Text(question.explanation).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 12))
    }
}
