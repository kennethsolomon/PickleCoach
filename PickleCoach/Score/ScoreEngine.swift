import Foundation

enum Team: Int, CaseIterable, Codable {
    case a
    case b

    var other: Team { self == .a ? .b : .a }
}

enum MatchFormat: String, CaseIterable, Codable, Identifiable {
    case doubles
    case singles

    var id: String { rawValue }
    var title: String { self == .doubles ? "Doubles" : "Singles" }
}

enum ScoringSystem: String, CaseIterable, Codable, Identifiable {
    case sideOut
    case rally

    var id: String { rawValue }
    var title: String { self == .sideOut ? "Side-out" : "Rally" }
}

enum CourtSide {
    case right
    case left

    var title: String { self == .right ? "right" : "left" }
}

struct GameConfig: Equatable, Codable {
    var format: MatchFormat = .doubles
    var scoring: ScoringSystem = .sideOut
    var target: Int = 11
    var firstServingTeam: Team = .a

    /// Single games and tie-breakers change ends at 6 / 8 / 11 (Rule 21.B).
    var endChangeScore: Int {
        switch target {
        case 15: 8
        case 21: 11
        default: (target + 1) / 2
        }
    }
}

/// Player index within a team: 0 is the team's starting server (on the right at the start of the game), 1 is the partner.
struct GameState: Equatable {
    let config: GameConfig
    private(set) var scores: [Int]
    private(set) var servingTeam: Team
    private(set) var serverNumber: Int
    private(set) var serverPlayer: Int
    private(set) var winner: Team?
    private(set) var endsChanged: Bool

    init(config: GameConfig) {
        self.config = config
        scores = [0, 0]
        servingTeam = config.firstServingTeam
        let usesTwoServers = config.format == .doubles && config.scoring == .sideOut
        serverNumber = usesTwoServers ? 2 : 1
        serverPlayer = 0
        winner = nil
        endsChanged = false
    }

    func score(of team: Team) -> Int { scores[team.rawValue] }

    var receivingTeam: Team { servingTeam.other }

    var isOver: Bool { winner != nil }

    /// Starting server is on the right when their team's score is even (Rules 5.A.1, 5.B.3).
    func side(ofPlayer player: Int, on team: Team) -> CourtSide {
        let even = score(of: team).isMultiple(of: 2)
        let startingServerOnRight = even
        return (player == 0) == startingServerOnRight ? .right : .left
    }

    func player(on side: CourtSide, of team: Team) -> Int {
        self.side(ofPlayer: 0, on: team) == side ? 0 : 1
    }

    var serverSide: CourtSide { side(ofPlayer: serverPlayer, on: servingTeam) }

    /// The receiver stands diagonally opposite the server, on the same-named side.
    var receiverPlayer: Int {
        switch config.format {
        case .singles: 0
        case .doubles: player(on: serverSide, of: receivingTeam)
        }
    }

    var scoreCall: String {
        let serving = score(of: servingTeam)
        let receiving = score(of: receivingTeam)
        if config.format == .doubles && config.scoring == .sideOut {
            return "\(serving)-\(receiving)-\(serverNumber)"
        }
        return "\(serving)-\(receiving)"
    }

    /// True once the first side reaches the end-change score, until acknowledged.
    var shouldChangeEnds: Bool {
        !endsChanged && !isOver && (scores.max() ?? 0) >= config.endChangeScore
    }

    func acknowledgingEndChange() -> GameState {
        var next = self
        next.endsChanged = true
        return next
    }

    func rallyWon(by team: Team) -> GameState {
        guard !isOver else { return self }
        var next = self
        if team == servingTeam {
            next.scores[team.rawValue] += 1
        } else {
            if config.scoring == .rally {
                next.scores[team.rawValue] += 1
            }
            next.passServe()
        }
        next.checkWinner()
        return next
    }

    private mutating func passServe() {
        let usesTwoServers = config.format == .doubles && config.scoring == .sideOut
        if usesTwoServers && serverNumber == 1 {
            serverNumber = 2
            serverPlayer = 1 - serverPlayer
            return
        }
        servingTeam = servingTeam.other
        serverNumber = 1
        serverPlayer = config.format == .doubles ? player(on: .right, of: servingTeam) : 0
    }

    private mutating func checkWinner() {
        for team in Team.allCases {
            let mine = score(of: team)
            let theirs = score(of: team.other)
            if mine >= config.target && mine - theirs >= 2 {
                winner = team
            }
        }
    }
}
