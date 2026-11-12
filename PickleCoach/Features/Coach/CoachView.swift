import FoundationModels
import SwiftUI

struct CoachView: View {
    @Environment(AppState.self) private var appState
    @State private var draft = ""
    @FocusState private var inputFocused: Bool

    private let suggestions = [
        "Can I stand in the kitchen?",
        "How do I call the score in doubles?",
        "Is a serve that hits the net legal?",
        "How do I hit a third-shot drop?",
        "What's the difference between a drop serve and a volley serve?",
        "How do I stop popping up my dinks?",
    ]

    var body: some View {
        let coach = appState.coach
        NavigationStack {
            Group {
                switch coach.availability {
                case .available:
                    chat(coach)
                case .unavailable(let reason):
                    unavailable(reason)
                }
            }
            .navigationTitle("Coach")
            .toolbar {
                if !coach.messages.isEmpty {
                    Button("New Chat", systemImage: "square.and.pencil") { coach.clear() }
                        .disabled(coach.isResponding)
                }
            }
            .navigationDestination(for: RuleTopic.self) { RuleDetailView(topic: $0) }
            .navigationDestination(for: Lesson.self) { LessonDetailView(lesson: $0) }
            .navigationDestination(for: Drill.self) { DrillDetailView(drill: $0) }
        }
    }

    private func chat(_ coach: CoachModel) -> some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        if coach.messages.isEmpty {
                            intro
                        }
                        ForEach(coach.messages) { message in
                            MessageRow(message: message, isStreaming: coach.isResponding && message.id == coach.messages.last?.id)
                                .id(message.id)
                        }
                    }
                    .padding()
                }
                .scrollDismissesKeyboard(.interactively)
                .simultaneousGesture(TapGesture().onEnded { inputFocused = false })
                .onChange(of: coach.messages.last?.text) {
                    if let last = coach.messages.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
            inputBar(coach)
        }
        .onAppear { coach.prewarm() }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Ask about rules or technique", systemImage: "sparkles")
                .font(.headline)
            Text("Answers come from Apple Intelligence running on your iPhone. They're based on this app's 2026 USA Pickleball rules guide and technique lessons. Tap a source under an answer to read the full rule.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ForEach(suggestions, id: \.self) { suggestion in
                Button {
                    Task { await appState.coach.send(suggestion) }
                } label: {
                    Text(suggestion)
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func inputBar(_ coach: CoachModel) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Ask the coach…", text: $draft, axis: .vertical)
                .lineLimit(1...4)
                .textFieldStyle(.roundedBorder)
                .focused($inputFocused)
                .submitLabel(.send)
                .onSubmit(send)
            Button(action: send) {
                Image(systemName: "arrow.up.circle.fill").font(.title)
            }
            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || coach.isResponding)
            .accessibilityLabel("Send")
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(.bar)
    }

    private func send() {
        let question = draft
        draft = ""
        inputFocused = false
        Task { await appState.coach.send(question) }
    }

    @ViewBuilder
    private func unavailable(_ reason: SystemLanguageModel.Availability.UnavailableReason) -> some View {
        switch reason {
        case .appleIntelligenceNotEnabled:
            ContentUnavailableView {
                Label("Turn On Apple Intelligence", systemImage: "apple.intelligence")
            } description: {
                Text("The coach uses Apple Intelligence on your iPhone. Turn it on in Settings > Apple Intelligence & Siri, then come back.")
            }
        case .modelNotReady:
            ContentUnavailableView {
                Label("Model Downloading", systemImage: "arrow.down.circle")
            } description: {
                Text("Apple Intelligence is still getting ready on this device. Keep your iPhone on Wi-Fi and charging, then try again soon.")
            }
        case .deviceNotEligible:
            ContentUnavailableView {
                Label("Not Supported", systemImage: "iphone.slash")
            } description: {
                Text("This device doesn't support Apple Intelligence. You can still use the Rules, Learn and Practice tabs.")
            }
        @unknown default:
            ContentUnavailableView("Coach Unavailable", systemImage: "exclamationmark.triangle",
                                   description: Text("Apple Intelligence isn't available right now."))
        }
    }
}

private struct MessageRow: View {
    @Environment(AppState.self) private var appState
    let message: ChatMessage
    let isStreaming: Bool

    var body: some View {
        switch message.role {
        case .user:
            HStack {
                Spacer(minLength: 40)
                Text(message.text)
                    .padding(12)
                    .background(Color.accentColor.opacity(0.2), in: .rect(cornerRadius: 16))
            }
        case .notice:
            Label(message.text, systemImage: "info.circle")
                .font(.footnote)
                .foregroundStyle(.secondary)
        case .coach:
            VStack(alignment: .leading, spacing: 8) {
                if message.text.isEmpty && isStreaming {
                    ProgressView().padding(12)
                } else {
                    Text(LocalizedStringKey(message.text))
                        .foregroundStyle(message.isError ? .red : .primary)
                        .textSelection(.enabled)
                        .padding(12)
                        .background(Color(.secondarySystemBackground), in: .rect(cornerRadius: 16))
                }
                if !message.sources.isEmpty && !message.isError {
                    sourceLinks
                }
            }
        }
    }

    private var sourceLinks: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(message.sources) { source in
                    switch source.source {
                    case .rule(let topicId):
                        if let topic = appState.content.ruleTopic(id: topicId) {
                            NavigationLink(value: topic) { chip(source.title, "book.closed") }
                        }
                    case .lesson(let lessonId):
                        if let lesson = appState.content.lesson(id: lessonId) {
                            NavigationLink(value: lesson) { chip(source.title, "figure.pickleball") }
                        }
                    }
                }
            }
        }
    }

    private func chip(_ title: String, _ symbol: String) -> some View {
        Label(title, systemImage: symbol)
            .font(.caption)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.thinMaterial, in: .capsule)
    }
}
