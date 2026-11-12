import Testing
@testable import PickleCoach

@MainActor
struct ScoreEngineTests {
    private func doubles(scoring: ScoringSystem = .sideOut, target: Int = 11) -> GameState {
        GameState(config: GameConfig(format: .doubles, scoring: scoring, target: target, firstServingTeam: .a))
    }

    @Test func doublesStartsAtZeroZeroTwo() {
        let game = doubles()
        #expect(game.scoreCall == "0-0-2")
        #expect(game.servingTeam == .a)
        #expect(game.serverPlayer == 0)
        #expect(game.serverSide == .right)
    }

    @Test func firstTeamLosesRallyAtStartIsImmediateSideOut() {
        let game = doubles().rallyWon(by: .b)
        #expect(game.servingTeam == .b)
        #expect(game.serverNumber == 1)
        #expect(game.scoreCall == "0-0-1")
        #expect(game.serverPlayer == 0)
        #expect(game.serverSide == .right)
    }

    @Test func servingTeamScoresAndServerSwitchesSides() {
        let game = doubles().rallyWon(by: .a)
        #expect(game.score(of: .a) == 1)
        #expect(game.scoreCall == "1-0-2")
        #expect(game.serverPlayer == 0)
        #expect(game.serverSide == .left)
    }

    @Test func receivingTeamNeverScoresInSideOut() {
        let game = doubles().rallyWon(by: .b).rallyWon(by: .a)
        #expect(game.score(of: .a) == 0)
        #expect(game.score(of: .b) == 0)
    }

    @Test func firstServerFaultPassesToPartnerThenSideOut() {
        var game = doubles().rallyWon(by: .b)
        game = game.rallyWon(by: .b)
        #expect(game.scoreCall == "1-0-1")
        game = game.rallyWon(by: .a)
        #expect(game.servingTeam == .b)
        #expect(game.serverNumber == 2)
        #expect(game.serverPlayer == 1)
        #expect(game.scoreCall == "1-0-2")
        #expect(game.serverSide == .right)
        game = game.rallyWon(by: .a)
        #expect(game.servingTeam == .a)
        #expect(game.serverNumber == 1)
    }

    @Test func afterSideOutRightSidePlayerServesFirstBasedOnScore() {
        var game = doubles().rallyWon(by: .a)
        game = game.rallyWon(by: .b)
        game = game.rallyWon(by: .a)
        game = game.rallyWon(by: .a)
        #expect(game.servingTeam == .a)
        #expect(game.serverNumber == 1)
        #expect(game.serverPlayer == 1)
        #expect(game.serverSide == .right)
        #expect(game.scoreCall == "1-0-1")
    }

    @Test func receiverIsDiagonalSameNamedSide() {
        let game = doubles().rallyWon(by: .a)
        #expect(game.serverSide == .left)
        #expect(game.side(ofPlayer: game.receiverPlayer, on: .b) == .left)
    }

    @Test func gameRequiresTwoPointLead() {
        var game = GameState(config: GameConfig(format: .singles, scoring: .rally, target: 11, firstServingTeam: .a))
        for _ in 0..<10 { game = game.rallyWon(by: .a) }
        for _ in 0..<10 { game = game.rallyWon(by: .b) }
        game = game.rallyWon(by: .a)
        #expect(game.winner == nil)
        game = game.rallyWon(by: .a)
        #expect(game.winner == .a)
        #expect(game.rallyWon(by: .b) == game)
    }

    @Test func singlesServesFromSideMatchingOwnScore() {
        var game = GameState(config: GameConfig(format: .singles, scoring: .sideOut, target: 11, firstServingTeam: .a))
        #expect(game.scoreCall == "0-0")
        #expect(game.serverSide == .right)
        game = game.rallyWon(by: .a)
        #expect(game.serverSide == .left)
        game = game.rallyWon(by: .b)
        #expect(game.servingTeam == .b)
        #expect(game.serverSide == .right)
        #expect(game.scoreCall == "0-1")
    }

    @Test func rallyScoringDoublesAwardsPointAndServeToReceivers() {
        var game = doubles(scoring: .rally)
        #expect(game.scoreCall == "0-0")
        game = game.rallyWon(by: .b)
        #expect(game.score(of: .b) == 1)
        #expect(game.servingTeam == .b)
        #expect(game.serverPlayer == 1)
        #expect(game.serverSide == .right)
        game = game.rallyWon(by: .a)
        #expect(game.servingTeam == .a)
        #expect(game.score(of: .a) == 1)
    }

    @Test(arguments: [(11, 6), (15, 8), (21, 11)])
    func endChangeScores(target: Int, expected: Int) {
        #expect(GameConfig(target: target).endChangeScore == expected)
    }

    @Test func endChangeFlagsUntilAcknowledged() {
        var game = GameState(config: GameConfig(format: .singles, scoring: .rally, target: 11, firstServingTeam: .a))
        for _ in 0..<5 { game = game.rallyWon(by: .a) }
        #expect(!game.shouldChangeEnds)
        game = game.rallyWon(by: .a)
        #expect(game.shouldChangeEnds)
        game = game.acknowledgingEndChange().rallyWon(by: .a)
        #expect(!game.shouldChangeEnds)
    }
}
