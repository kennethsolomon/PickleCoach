import SwiftData
import SwiftUI

struct QuizHomeView: View {
    @Query(sort: \QuizAttempt.date, order: .reverse) private var attempts: [QuizAttempt]
    @State private var activeQuiz: QuizSession?
    @Environment(AppState.self) private var appState

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text("10 random questions on the 2026 rules.").font(.headline)
                    Text("Every answer explains the rule, so you learn as you go.")
                        .font(.subheadline).foregroundStyle(.secondary)
                    Button {
                        activeQuiz = QuizSession(questions: Array(appState.content.quiz.shuffled().prefix(10)))
                    } label: {
                        Label("Start Quiz", systemImage: "play.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 4)
                }
                .padding(.vertical, 6)
            }
            if !attempts.isEmpty {
                Section("History") {
                    if let best = attempts.max(by: { Double($0.correct) / Double($0.total) < Double($1.correct) / Double($1.total) }) {
                        LabeledContent("Best score", value: "\(best.correct)/\(best.total)")
                    }
                    ForEach(attempts.prefix(10)) { attempt in
                        LabeledContent(attempt.date.formatted(date: .abbreviated, time: .shortened),
                                       value: "\(attempt.correct)/\(attempt.total)")
                    }
                }
            }
        }
        .fullScreenCover(item: $activeQuiz) { session in
            QuizRunView(session: session)
        }
    }
}

struct QuizSession: Identifiable {
    let id = UUID()
    let questions: [QuizQuestion]
}

private struct QuizRunView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(AppState.self) private var appState
    let session: QuizSession

    @State private var index = 0
    @State private var selected: Int?
    @State private var correct = 0
    @State private var finished = false
    @State private var saveError: String?

    var body: some View {
        NavigationStack {
            Group {
                if finished {
                    results
                } else {
                    questionView(session.questions[index])
                }
            }
            .padding()
            .navigationTitle(finished ? "Results" : "Question \(index + 1) of \(session.questions.count)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") { dismiss() }
                }
            }
            .alert("Couldn't save result", isPresented: Binding(get: { saveError != nil }, set: { if !$0 { saveError = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(saveError ?? "")
            }
        }
    }

    private func questionView(_ question: QuizQuestion) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ProgressView(value: Double(index), total: Double(session.questions.count))
                Text(question.question).font(.title3.weight(.semibold))
                ForEach(Array(question.options.enumerated()), id: \.offset) { optionIndex, option in
                    Button {
                        guard selected == nil else { return }
                        selected = optionIndex
                        if optionIndex == question.answerIndex { correct += 1 }
                    } label: {
                        HStack {
                            Text(option).multilineTextAlignment(.leading)
                            Spacer()
                            if let selected {
                                if optionIndex == question.answerIndex {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                                } else if optionIndex == selected {
                                    Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                                }
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(background(for: optionIndex, question: question), in: .rect(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
                if selected != nil {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(selected == question.answerIndex ? "Correct!" : "Not quite.").font(.headline)
                        Text(question.explanation)
                        if let topic = appState.content.ruleTopic(id: question.ruleTopicId) {
                            Text(topic.refLabel).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Button(index + 1 < session.questions.count ? "Next Question" : "See Results") { next() }
                        .buttonStyle(.borderedProminent)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .sensoryFeedback(trigger: selected) { _, new in
            guard let new else { return nil }
            return new == question.answerIndex ? .success : .error
        }
    }

    private func background(for optionIndex: Int, question: QuizQuestion) -> Color {
        guard let selected else { return Color(.secondarySystemBackground) }
        if optionIndex == question.answerIndex { return .green.opacity(0.2) }
        if optionIndex == selected { return .red.opacity(0.2) }
        return Color(.secondarySystemBackground)
    }

    private var results: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("\(correct) / \(session.questions.count)")
                .font(.system(size: 64, weight: .bold, design: .rounded))
            Text(message).font(.title3).multilineTextAlignment(.center)
            Spacer()
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
    }

    private var message: String {
        let ratio = Double(correct) / Double(session.questions.count)
        switch ratio {
        case 0.9...: return "Rules expert! You could referee."
        case 0.7..<0.9: return "Solid. Review the ones you missed in the Rules tab."
        default: return "Keep going. Browse the Rules tab and try again."
        }
    }

    private func next() {
        if index + 1 < session.questions.count {
            index += 1
            selected = nil
            return
        }
        context.insert(QuizAttempt(correct: correct, total: session.questions.count))
        do {
            try context.save()
        } catch {
            saveError = error.localizedDescription
        }
        finished = true
    }
}
