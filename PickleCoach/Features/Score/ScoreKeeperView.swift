import SwiftUI

struct ScoreKeeperView: View {
    @AppStorage("score.teamA") private var teamAName = "Us"
    @AppStorage("score.teamB") private var teamBName = "Them"
    @AppStorage("score.a0") private var a0 = "Player 1"
    @AppStorage("score.a1") private var a1 = "Player 2"
    @AppStorage("score.b0") private var b0 = "Player 3"
    @AppStorage("score.b1") private var b1 = "Player 4"

    @State private var config = GameConfig()
    @State private var game = GameState(config: GameConfig())
    @State private var history: [GameState] = []
    @State private var showingSetup = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    scoreCall
                    CourtPositionsView(game: game, names: names)
                    serveInfo
                    rallyButtons
                    if game.shouldChangeEnds {
                        endChangeBanner
                    }
                }
                .padding()
            }
            .navigationTitle("Score")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Undo", systemImage: "arrow.uturn.backward") { undo() }
                        .disabled(history.isEmpty)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Setup", systemImage: "slider.horizontal.3") { showingSetup = true }
                }
            }
            .sheet(isPresented: $showingSetup) {
                setupSheet
            }
            .sensoryFeedback(.impact, trigger: game.scores)
        }
    }

    private var names: [[String]] { [[a0, a1], [b0, b1]] }

    private func teamName(_ team: Team) -> String { team == .a ? teamAName : teamBName }

    private var scoreCall: some View {
        VStack(spacing: 4) {
            if let winner = game.winner {
                Text("\(teamName(winner)) win!")
                    .font(.largeTitle.bold())
                Text("\(game.score(of: .a)) – \(game.score(of: .b))")
                    .font(.title.monospacedDigit())
                Button("New Game", systemImage: "arrow.clockwise") { newGame() }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 6)
            } else {
                Text("Call the score")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(game.scoreCall)
                    .font(.system(size: 64, weight: .heavy, design: .rounded).monospacedDigit())
                    .contentTransition(.numericText())
                    .animation(.snappy, value: game.scoreCall)
                    .accessibilityLabel("Score call \(game.scoreCall.replacingOccurrences(of: "-", with: " "))")
                HStack(spacing: 24) {
                    teamScore(.a)
                    teamScore(.b)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func teamScore(_ team: Team) -> some View {
        VStack {
            Text(teamName(team)).font(.caption.bold()).foregroundStyle(team == .a ? DiagramPalette.us : DiagramPalette.them)
            Text("\(game.score(of: team))").font(.title2.monospacedDigit().bold())
        }
    }

    private var serveInfo: some View {
        let server = names[game.servingTeam.rawValue][game.serverPlayer]
        let receiver = names[game.receivingTeam.rawValue][game.receiverPlayer]
        return VStack(alignment: .leading, spacing: 6) {
            if !game.isOver {
                Label {
                    Text("**\(game.config.format == .doubles ? server : teamName(game.servingTeam))** serves from the **\(game.serverSide.title)**")
                } icon: {
                    Image(systemName: "figure.pickleball")
                }
                Label {
                    Text("**\(game.config.format == .doubles ? receiver : teamName(game.receivingTeam))** receives")
                } icon: {
                    Image(systemName: "arrow.down.left")
                }
                if game.config.format == .doubles && game.config.scoring == .sideOut {
                    Text(game.serverNumber == 1 ? "First server. If this rally is lost, the partner serves next." : "Second server. If this rally is lost, it's a side out.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var rallyButtons: some View {
        HStack(spacing: 12) {
            ForEach(Team.allCases, id: \.self) { team in
                Button {
                    record(team)
                } label: {
                    VStack(spacing: 4) {
                        Text("\(teamName(team))").font(.headline)
                        Text(team == game.servingTeam ? "won rally (point)" : (game.config.scoring == .rally ? "won rally (point + serve)" : "won rally (serve)"))
                            .font(.caption)
                    }
                    .frame(maxWidth: .infinity, minHeight: 72)
                }
                .buttonStyle(.borderedProminent)
                .tint(team == .a ? DiagramPalette.us : DiagramPalette.them)
                .disabled(game.isOver)
            }
        }
    }

    private var endChangeBanner: some View {
        HStack {
            Label("Switch ends (\(game.config.endChangeScore) points reached in a single game)", systemImage: "arrow.left.arrow.right")
                .font(.subheadline)
            Spacer()
            Button("Done") { game = game.acknowledgingEndChange() }
        }
        .padding()
        .background(.yellow.opacity(0.25), in: .rect(cornerRadius: 12))
    }

    private var setupSheet: some View {
        NavigationStack {
            Form {
                Section("Format") {
                    Picker("Match", selection: $config.format) {
                        ForEach(MatchFormat.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Scoring", selection: $config.scoring) {
                        ForEach(ScoringSystem.allCases) { Text($0.title).tag($0) }
                    }
                    Picker("Play to", selection: $config.target) {
                        ForEach([11, 15, 21], id: \.self) { Text("\($0)").tag($0) }
                    }
                    Picker("Serves first", selection: $config.firstServingTeam) {
                        Text(teamAName).tag(Team.a)
                        Text(teamBName).tag(Team.b)
                    }
                }
                Section("Team A") {
                    TextField("Team name", text: $teamAName)
                    TextField("Starting server (right side)", text: $a0)
                    if config.format == .doubles { TextField("Partner (left side)", text: $a1) }
                }
                Section("Team B") {
                    TextField("Team name", text: $teamBName)
                    TextField("Starting server (right side)", text: $b0)
                    if config.format == .doubles { TextField("Partner (left side)", text: $b1) }
                }
                Section {
                    Text("Side-out: only the serving team scores. Rally: every rally scores a point (provisional rule 14.A).")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Game Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start New Game") {
                        newGame()
                        showingSetup = false
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showingSetup = false }
                }
            }
        }
    }

    private func record(_ team: Team) {
        history.append(game)
        withAnimation(.snappy) { game = game.rallyWon(by: team) }
    }

    private func undo() {
        guard let previous = history.popLast() else { return }
        withAnimation(.snappy) { game = previous }
    }

    private func newGame() {
        history.removeAll()
        game = GameState(config: config)
    }
}

private struct CourtPositionsView: View {
    let game: GameState
    let names: [[String]]

    var body: some View {
        HStack(spacing: 0) {
            half(.a)
            Rectangle().fill(.white).frame(width: 3)
            half(.b)
        }
        .frame(height: 150)
        .background(DiagramPalette.court, in: .rect(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(.white, lineWidth: 2))
        .accessibilityElement(children: .combine)
    }

    /// Team A faces right: their right side is the bottom of the view. Team B faces left: their right side is the top.
    private func half(_ team: Team) -> some View {
        let topSide: CourtSide = team == .a ? .left : .right
        let bottomSide: CourtSide = team == .a ? .right : .left
        return VStack(spacing: 0) {
            slot(team, topSide)
            Rectangle().fill(.white.opacity(0.8)).frame(height: 2)
            slot(team, bottomSide)
        }
    }

    @ViewBuilder
    private func slot(_ team: Team, _ side: CourtSide) -> some View {
        let isSingles = game.config.format == .singles
        let player = isSingles ? 0 : game.player(on: side, of: team)
        let occupied = !isSingles || game.side(ofPlayer: 0, on: team) == side
        let isServer = !game.isOver && team == game.servingTeam && player == game.serverPlayer && occupied
        let isReceiver = !game.isOver && team == game.receivingTeam && player == game.receiverPlayer && occupied
        ZStack {
            if occupied {
                VStack(spacing: 2) {
                    HStack(spacing: 4) {
                        if isServer { Image(systemName: "circle.fill").foregroundStyle(DiagramPalette.ball).font(.caption2) }
                        Text(names[team.rawValue][player])
                            .font(.caption.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(DiagramPalette.team(team == .a ? .us : .them), in: .capsule)
                    .foregroundStyle(.black)
                    Text(isServer ? "SERVER" : isReceiver ? "RECEIVER" : "\(side.title) side")
                        .font(.caption2.bold())
                        .foregroundStyle(.white.opacity(isServer || isReceiver ? 1 : 0.7))
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
