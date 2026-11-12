import Testing
@testable import PickleCoach

@MainActor
struct ContentTests {
    private let content: AppContent

    init() throws {
        content = try ContentLoader.loadBundled(from: .main)
    }

    @Test func allContentLoads() {
        #expect(!content.ruleCategories.isEmpty)
        #expect(content.levels.count == 7)
        #expect(!content.lessons.isEmpty)
        #expect(!content.drills.isEmpty)
        #expect(content.quiz.count >= 20)
    }

    @Test func identifiersAreUnique() {
        let ids = content.allRuleTopics.map(\.id) + content.lessons.map(\.id) + content.drills.map(\.id)
            + content.quiz.map(\.id) + content.levels.map(\.id) + content.levels.flatMap(\.skills).map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    private var referencedDiagrams: [String] {
        content.lessons.flatMap(\.diagrams) + content.allRuleTopics.compactMap(\.diagram) + content.drills.flatMap(\.diagrams)
    }

    @Test func everyReferencedDiagramExists() {
        let referenced = referencedDiagrams
        for id in referenced {
            #expect(DiagramLibrary.diagram(id: id) != nil, "Missing diagram \(id)")
        }
    }

    @Test func everyDiagramIsUsed() {
        let referenced = Set(referencedDiagrams)
        for diagram in DiagramLibrary.all {
            #expect(referenced.contains(diagram.id), "Unused diagram \(diagram.id)")
        }
    }

    @Test func everyDrillHasPositionAndFormAnimation() {
        for drill in content.drills {
            #expect(!drill.diagrams.isEmpty, "Drill \(drill.id) has no diagram")
        }
    }

    @Test func lessonAndDrillReferencesResolve() {
        for lesson in content.lessons {
            #expect(content.level(id: lesson.levelId) != nil, "Lesson \(lesson.id) has unknown level")
            for drillId in lesson.drillIds {
                #expect(content.drill(id: drillId) != nil, "Lesson \(lesson.id) references missing drill \(drillId)")
            }
        }
        for drill in content.drills {
            #expect(content.level(id: drill.levelId) != nil, "Drill \(drill.id) has unknown level")
            #expect(drill.timer.rounds > 0 && drill.timer.workSeconds > 0)
        }
    }

    @Test func quizQuestionsAreValid() {
        for q in content.quiz {
            #expect(q.options.indices.contains(q.answerIndex), "Quiz \(q.id) answer out of range")
            #expect(content.ruleTopic(id: q.ruleTopicId) != nil, "Quiz \(q.id) references missing rule \(q.ruleTopicId)")
        }
    }

    @Test func diagramCaptionsAndFlightsFitDuration() {
        for diagram in DiagramLibrary.all {
            for caption in diagram.captions {
                #expect(caption.window.end <= diagram.duration + 0.001, "\(diagram.id) caption exceeds duration")
            }
            for case .ball(let path) in diagram.elements {
                for flight in path.flights {
                    #expect(flight.start <= flight.end && flight.end <= diagram.duration + 0.001, "\(diagram.id) flight out of range")
                }
            }
        }
    }
}
