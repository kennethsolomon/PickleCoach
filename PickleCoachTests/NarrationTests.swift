import Foundation
import Testing
@testable import PickleCoach

@MainActor
struct NarrationTests {
    private let content: AppContent

    init() throws {
        content = try ContentLoader.loadBundled(from: .main)
    }

    private func bundled(_ file: String) -> Bool {
        let name = (file as NSString).deletingPathExtension
        return Bundle.main.url(forResource: name, withExtension: "mp3") != nil
    }

    @Test func everyDiagramHasNarrationMatchingItsCaptions() {
        for diagram in DiagramLibrary.all {
            guard let narration = content.narration.diagrams[diagram.id] else {
                Issue.record("No narration for \(diagram.id). Run scripts/generate_narration.py")
                continue
            }
            #expect(narration.captions == diagram.captions.sorted { $0.window.start < $1.window.start }.map(\.text),
                    "Narration for \(diagram.id) is stale. Re-run scripts/generate_narration.py")
            #expect(bundled(narration.file), "Missing \(narration.file)")
        }
    }

    @Test func everyRuleAndLessonHasNarration() {
        for topic in content.allRuleTopics {
            let narration = content.narration.topics[NarrationManifest.ruleKey(topic.id)]
            #expect(narration != nil, "No narration for rule \(topic.id)")
            #expect(narration?.segments.filter { $0.kind == .point }.count == topic.points.count, "Stale narration for rule \(topic.id)")
            if let narration { #expect(bundled(narration.file)) }
        }
        for lesson in content.lessons {
            let narration = content.narration.topics[NarrationManifest.lessonKey(lesson.id)]
            #expect(narration != nil, "No narration for lesson \(lesson.id)")
            #expect(narration?.segments.filter { $0.kind == .step }.count == lesson.steps.count, "Stale narration for lesson \(lesson.id)")
            if let narration { #expect(bundled(narration.file)) }
        }
    }

    @Test func spansAreContiguousAndCoverTheDiagram() {
        for diagram in DiagramLibrary.all {
            guard let spans = content.narration.diagrams[diagram.id]?.spans else { continue }
            #expect(spans.first?.audioStart == 0)
            #expect(abs((spans.last?.diagramEnd ?? 0) - diagram.duration) < 0.01, "\(diagram.id) spans don't reach the end")
            for (a, b) in zip(spans, spans.dropFirst()) {
                #expect(abs(a.audioEnd - b.audioStart) < 0.01, "\(diagram.id) audio gap")
                #expect(b.diagramStart >= a.diagramEnd - 0.01, "\(diagram.id) diagram time goes backwards")
            }
        }
    }

    @Test func audioTimeMapsOntoDiagramTimeWithHolds() {
        let narration = NarrationManifest.DiagramNarration(
            file: "x.mp3", duration: 10, captions: ["a"],
            spans: [
                .init(audioStart: 0, audioEnd: 3, diagramStart: 0, diagramEnd: 2),
                .init(audioStart: 3, audioEnd: 6, diagramStart: 2, diagramEnd: 2),
                .init(audioStart: 6, audioEnd: 8, diagramStart: 2, diagramEnd: 4),
            ])
        #expect(narration.diagramTime(atAudio: 1.5) == 1)
        #expect(narration.diagramTime(atAudio: 4.5) == 2)
        #expect(narration.diagramTime(atAudio: 7) == 3)
        #expect(narration.diagramTime(atAudio: 99) == 4)
    }

    @Test func activeSegmentFollowsAudioTime() {
        let narration = NarrationManifest.TopicNarration(file: "x.mp3", duration: 5, segments: [
            .init(kind: .title, index: nil, text: "T", start: 0, end: 1),
            .init(kind: .point, index: 0, text: "P", start: 1.5, end: 3),
        ])
        #expect(narration.activeSegment(at: 0.5)?.kind == .title)
        #expect(narration.activeSegment(at: 2)?.index == 0)
    }
}
