import CoreGraphics

enum DiagramLibrary {
    static let all: [Diagram] = [
        courtOverview, serveDiagonal, twoBounce, kitchenVolley, kitchenMomentum, doublesRotation,
        readyStance, splitStep, shuffleStep, crossoverStep, serveMotion, returnAndApproach,
        dink, thirdShotDrop, volleyPunch, transitionReset, lobOverhead, drive, stacking,
        erne, atp, partnerShift, groundstroke,
        drillServeTargets, drillWallRally, drillCoopRally, drillCrosscourtDink, drillSkinnySingles,
        drillDropLadder, drillVolleyHands, drillSpeedupCounter, drillPressureStart,
    ]

    private static let byId: [String: Diagram] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func diagram(id: String) -> Diagram? { byId[id] }
}

// MARK: - Builders

private func moving(_ label: String, _ team: TeamColor, _ keys: [(Double, CGPoint)]) -> DiagramElement {
    .player(PlayerMark(label: label, team: team, position: Track(keys)))
}

private func still(_ label: String, _ team: TeamColor, _ p: CGPoint) -> DiagramElement {
    .player(PlayerMark(label: label, team: team, position: Track(constant: p)))
}

private func zone(_ rect: CGRect, _ tone: Tone, _ label: String?, _ start: Double, _ end: Double) -> DiagramElement {
    .zone(ZoneMark(rect: rect, tone: tone, label: label, window: TimeWindow(start, end)))
}

private func text(_ s: String, _ at: CGPoint, _ tone: Tone = .neutral, _ start: Double? = nil, _ end: Double? = nil) -> DiagramElement {
    let window = start.map { TimeWindow($0, end ?? .infinity) }
    return .label(LabelMark(text: s, at: at, tone: tone, window: window))
}

private func arrow(_ from: CGPoint, _ to: CGPoint, _ tone: Tone, _ start: Double, _ end: Double, dashed: Bool = false) -> DiagramElement {
    .arrow(ArrowMark(from: from, to: to, tone: tone, dashed: dashed, window: TimeWindow(start, end)))
}

private func ball(_ flights: [Flight]) -> DiagramElement { .ball(BallPath(flights: flights)) }

private func figure(_ team: TeamColor, facesRight: Bool = true, root: [(Double, CGPoint)], poses: [(Double, Pose)]) -> DiagramElement {
    .figure(FigureMark(team: team, facesRight: facesRight, root: Track(root), pose: Track(poses)))
}

private struct Step {
    let start: Double
    let end: Double
    let to: CGPoint
    let angle: Double?

    init(_ start: Double, _ end: Double, _ to: CGPoint, angle: Double? = nil) {
        self.start = start
        self.end = end
        self.to = to
        self.angle = angle
    }
}

private func footTracks(start: CGPoint, angle: Double, steps: [Step]) -> (position: Track<CGPoint>, angle: Track<Double>, lift: Track<Double>) {
    var positions: [(Double, CGPoint)] = [(0, start)]
    var angles: [(Double, Double)] = [(0, angle)]
    var lifts: [(Double, Double)] = [(0, 0)]
    var current = start
    var currentAngle = angle
    for step in steps {
        positions.append((step.start, current))
        positions.append((step.end, step.to))
        angles.append((step.start, currentAngle))
        currentAngle = step.angle ?? currentAngle
        angles.append((step.end, currentAngle))
        lifts.append((step.start, 0))
        lifts.append(((step.start + step.end) / 2, 1))
        lifts.append((step.end, 0))
        current = step.to
    }
    return (Track(positions), Track(angles), Track(lifts))
}

private func feet(left: (CGPoint, [Step]), right: (CGPoint, [Step]), hipAngles: [(Double, Double)] = [(0, 0)]) -> [DiagramElement] {
    let l = footTracks(start: left.0, angle: 0, steps: left.1)
    let r = footTracks(start: right.0, angle: 0, steps: right.1)
    return [
        .hips(HipsMark(left: l.position, right: r.position, angle: Track(hipAngles))),
        .foot(FootMark(side: .left, position: l.position, angle: l.angle, lift: l.lift)),
        .foot(FootMark(side: .right, position: r.position, angle: r.angle, lift: r.lift)),
    ]
}

private func closeUp(netX: Double? = 7, minX: Double = -4, maxX: Double = 15, maxY: Double = 7.5) -> Stage {
    let kitchens: [ClosedRange<Double>] = netX.map { [($0 - 7)...$0, $0...($0 + 7)] } ?? []
    return .side(viewport: CGRect(x: minX, y: -0.6, width: maxX - minX, height: maxY + 0.6),
                 netX: netX, kitchenSpans: kitchens, baselines: [])
}

private func wideSide(maxY: Double = 10) -> Stage {
    .side(viewport: CGRect(x: -26, y: -1, width: 38, height: maxY + 1),
          netX: 0, kitchenSpans: [-7...0, 0...7], baselines: [-22])
}

// MARK: - Court diagrams

private let courtOverview = Diagram(
    id: "court-overview", title: "Court Zones", duration: 10, stage: .fullCourt,
    elements: [
        zone(CGRect(x: 0, y: 15, width: 20, height: 7), .highlight, "Kitchen", 0, 2.5),
        zone(CGRect(x: 0, y: 22, width: 20, height: 7), .highlight, "Kitchen", 0, 2.5),
        zone(CGRect(x: 10, y: 0, width: 10, height: 15), .good, "Right", 2.5, 5),
        zone(CGRect(x: 0, y: 0, width: 10, height: 15), .good, "Left", 2.5, 5),
        zone(CGRect(x: 0, y: 6, width: 20, height: 9), .bad, "Transition", 5, 7.5),
        zone(CGRect(x: 0, y: -3, width: 20, height: 3), .highlight, "Serve", 7.5, 10),
        text("44 ft", pt(-2, 22)),
        text("20 ft", pt(10, -2.8)),
        text("NET", pt(22.4, 22), .neutral),
    ],
    captions: [
        Caption(0, 2.5, "The kitchen (non-volley zone) is 7 ft deep on each side of the net. No volleys while touching it."),
        Caption(2.5, 5, "The centerline splits each side into right and left service courts."),
        Caption(5, 7.5, "The transition zone: move through it quickly and don't stay there."),
        Caption(7.5, 10, "Serve from behind the baseline, between the centerline and sideline."),
    ]
)

private let serveDiagonal = Diagram(
    id: "serve-diagonal", title: "Serving Diagonally", duration: 6.5, stage: .fullCourt,
    elements: [
        zone(CGRect(x: 10, y: -3, width: 10, height: 3), .highlight, "Serve here", 0, 1.6),
        zone(CGRect(x: 0, y: 22, width: 20, height: 7), .bad, "Must clear", 0.6, 6.5),
        zone(CGRect(x: 0, y: 29, width: 10, height: 15), .good, "Target", 0.6, 6.5),
        still("S", .us, pt(15, -1.4)),
        still("P", .us, pt(5, -1.4)),
        still("R", .them, pt(5, 45.6)),
        still("RP", .them, pt(15, 29.9)),
        ball([
            .court(0.8, 2.3, from: (15, -0.4, 2), to: (6, 37, 0), apex: 7, bounce: "IN"),
            .court(2.3, 2.8, from: (6, 37, 0), to: (5.3, 44.4, 2.2), apex: 1.2),
        ]),
    ],
    captions: [
        Caption(0, 0.8, "Stand behind the baseline on the correct side. No foot on the line."),
        Caption(0.8, 2.3, "Serve cross-court (diagonally) to the opposite service court."),
        Caption(2.3, 6.5, "The serve must clear the kitchen. A serve on the kitchen line is OUT."),
    ]
)

private let twoBounce = Diagram(
    id: "two-bounce", title: "Two-Bounce Rule", duration: 10, stage: .fullCourt,
    elements: [
        moving("S", .us, [(0, pt(15, -1.2)), (5.2, pt(15, -1.2)), (7.6, pt(14, 9))]),
        moving("P", .us, [(0, pt(5, -1.2)), (5.2, pt(5, -1.2)), (7.6, pt(6, 9))]),
        moving("R", .them, [(0, pt(5, 45.6)), (2.6, pt(5, 45.6)), (5, pt(5.5, 29.9))]),
        still("RP", .them, pt(15, 29.9)),
        zone(CGRect(x: 0, y: -3, width: 20, height: 9), .highlight, "Stay back!", 2.6, 5),
        ball([
            .court(0.4, 1.9, from: (15, -0.4, 2), to: (6, 37, 0), apex: 7, bounce: "1"),
            .court(1.9, 2.4, from: (6, 37, 0), to: (5.4, 44.5, 2.2), apex: 1.2),
            .court(2.4, 4.4, from: (5.4, 44.5, 2.2), to: (13, 6, 0), apex: 8, bounce: "2"),
            .court(4.4, 4.9, from: (13, 6, 0), to: (14.5, 0, 2.2), apex: 1.2),
            .court(5, 7, from: (14.5, 0, 2.2), to: (7, 26, 0), apex: 6),
        ]),
        text("Volleys allowed now", pt(-2, 22), .good, 7.2, 10),
    ],
    captions: [
        Caption(0, 2.4, "Bounce 1: the receiver must let the serve bounce."),
        Caption(2.4, 4.9, "Bounce 2: the serving team must let the return bounce, so they stay back."),
        Caption(4.9, 7.4, "Meanwhile the receivers move up to the kitchen line."),
        Caption(7.4, 10, "After both bounces, anyone may volley (from outside the kitchen)."),
    ]
)

private let doublesRotation = Diagram(
    id: "doubles-rotation", title: "Doubles Serving Order", duration: 14.5, stage: .fullCourt,
    elements: [
        moving("A1", .us, [(0, pt(15, -1.4)), (3.0, pt(15, -1.4)), (3.5, pt(5, -1.4))]),
        moving("A2", .us, [(0, pt(5, -1.4)), (3.0, pt(5, -1.4)), (3.5, pt(15, -1.4))]),
        still("B1", .them, pt(5, 45.6)),
        still("B2", .them, pt(15, 45.6)),
        text("0-0-2", pt(-2.2, 22), .highlight, 0, 3),
        text("1-0-2", pt(-2.2, 22), .highlight, 3, 5.4),
        text("0-1-1", pt(-2.2, 22), .highlight, 5.4, 8.4),
        text("0-1-2", pt(-2.2, 22), .highlight, 8.4, 11.4),
        text("1-0-1", pt(-2.2, 22), .highlight, 11.4, 14.5),
        ball([
            .court(0.6, 1.8, from: (15, -0.4, 2), to: (6, 36, 0), apex: 6, marks: true),
            .court(3.7, 4.9, from: (5, -0.4, 2), to: (14, 36, 0), apex: 6, marks: true),
            .court(6.0, 7.2, from: (5, 44.4, 2), to: (15, 8, 0), apex: 6, marks: true),
            .court(9.0, 10.2, from: (15, 44.4, 2), to: (5, 8, 0), apex: 6, marks: true),
            .court(12.0, 13.2, from: (15, -0.4, 2), to: (6, 36, 0), apex: 6, marks: true),
        ]),
    ],
    captions: [
        Caption(0, 3, "0-0-2: A1 (starting server) serves from the right. Only one server in the first turn."),
        Caption(3, 5.4, "A wins the rally: 1 point. A1 switches sides and serves again from the left."),
        Caption(5.4, 8.4, "A loses a rally: side out. B's player on the right (B1) is server 1."),
        Caption(8.4, 11.4, "B loses a rally: server 2 (B2) serves from where they're standing."),
        Caption(11.4, 14.5, "Side out. A's score is odd, so A2 is on the right and serves first."),
    ]
)

private let returnAndApproach = Diagram(
    id: "return-and-approach", title: "Return & Approach", duration: 8, stage: .fullCourt,
    elements: [
        moving("R", .us, [(0, pt(15, -1.5)), (1.9, pt(15, -1.5)), (4.4, pt(14, 13.8)), (4.8, pt(14, 14.2))]),
        still("P", .us, pt(5, 14.2)),
        still("S", .them, pt(5, 45.6)),
        still("SP", .them, pt(15, 45.6)),
        text("Split step!", pt(11, 11), .highlight, 4.3, 5.8),
        ball([
            .court(0, 1.3, from: (5, 44.5, 2), to: (14, 6, 0), apex: 6, marks: true),
            .court(1.3, 1.8, from: (14, 6, 0), to: (14.8, -0.4, 2.2), apex: 1.2),
            .court(1.8, 3.8, from: (14.8, -0.4, 2.2), to: (6, 39, 0), apex: 9, bounce: "deep"),
            .court(3.8, 4.3, from: (6, 39, 0), to: (5.5, 44.4, 2.2), apex: 1.2),
            .court(4.3, 6.0, from: (5.5, 44.4, 2.2), to: (10, 17.5, 0), apex: 6),
        ]),
    ],
    captions: [
        Caption(0, 1.8, "Let the serve bounce, then hit a deep, high return."),
        Caption(1.8, 4.3, "Run to the kitchen line while your return is in the air."),
        Caption(4.3, 6, "Split step as the opponent hits the third shot."),
        Caption(6, 8, "Now you and your partner are side by side at the line."),
    ]
)

private let transitionReset = Diagram(
    id: "transition-reset", title: "Reset Through Transition", duration: 9, stage: .fullCourt,
    elements: [
        moving("A1", .us, [(0, pt(6, -1)), (1.0, pt(6, 7.5)), (2.0, pt(6, 7.5)), (3.2, pt(6, 10.5)), (3.6, pt(6, 10.5)), (5.6, pt(6, 14.2))]),
        moving("A2", .us, [(0, pt(14, -1)), (1.0, pt(14, 7.5)), (2.0, pt(14, 7.5)), (3.2, pt(14, 10.5)), (3.6, pt(14, 10.5)), (5.6, pt(14, 14.2))]),
        still("O1", .them, pt(14, 29.9)),
        still("O2", .them, pt(6, 29.9)),
        zone(CGRect(x: 0, y: 6, width: 20, height: 9), .highlight, nil, 0.8, 3.6),
        text("Soft reset", pt(7, 18), .good, 1.8, 3.4),
        ball([
            .court(0, 1.1, from: (14, 0.5, 2), to: (14.5, 28.6, 2.5), apex: 2),
            .court(1.1, 1.7, from: (14.5, 28.6, 2.5), to: (6.6, 8.6, 0.6), apex: 0),
            .court(1.7, 3.3, from: (6.6, 8.6, 0.6), to: (8, 25.5, 0), apex: 4, marks: true),
            .court(3.3, 3.8, from: (8, 25.5, 0), to: (6.5, 28.6, 1.8), apex: 0.8),
            .court(3.8, 5.0, from: (6.5, 28.6, 1.8), to: (7, 17.5, 0), apex: 3, marks: true),
            .court(5.0, 5.6, from: (7, 17.5, 0), to: (6.6, 15.4, 1.8), apex: 0.6),
        ]),
    ],
    captions: [
        Caption(0, 1.1, "Move up after your shot, then split step in the transition zone."),
        Caption(1.1, 3.3, "Hard ball at your feet: absorb it with a soft reset into their kitchen."),
        Caption(3.3, 5.6, "Keep moving forward between shots."),
        Caption(5.6, 9, "You made it. Both partners are at the kitchen line."),
    ]
)

private let partnerShift: Diagram = {
    let a1 = Track<CGPoint>([(0, pt(6, 14.2)), (0.4, pt(6, 14.2)), (1.4, pt(10, 14.2)), (3.6, pt(10, 14.2)), (4.8, pt(3, 14.2)), (6.4, pt(3, 14.2)), (7.6, pt(6, 14.2))])
    let a2 = Track<CGPoint>([(0, pt(14, 14.2)), (0.4, pt(14, 14.2)), (1.4, pt(17.5, 14.2)), (3.6, pt(17.5, 14.2)), (4.8, pt(10, 14.2)), (6.4, pt(10, 14.2)), (7.6, pt(14, 14.2))])
    return Diagram(
        id: "partner-shift", title: "Move Like a Rope", duration: 9, stage: .fullCourt,
        elements: [
            .link(LinkMark(a: a1, b: a2, label: "rope")),
            .player(PlayerMark(label: "A1", team: .us, position: a1)),
            .player(PlayerMark(label: "A2", team: .us, position: a2)),
            still("O1", .them, pt(14, 29.9)),
            still("O2", .them, pt(6, 29.9)),
            ball([
                .court(0, 1.2, from: (6.5, 28.6, 1.8), to: (17.5, 18.5, 0), apex: 3, marks: true),
                .court(1.2, 1.8, from: (17.5, 18.5, 0), to: (17.3, 15.4, 1.8), apex: 0.6),
                .court(1.8, 3.0, from: (17.3, 15.4, 1.8), to: (8, 25.5, 0), apex: 3),
                .court(3.0, 3.4, from: (8, 25.5, 0), to: (6.5, 28.6, 1.8), apex: 0.6),
                .court(3.4, 4.6, from: (6.5, 28.6, 1.8), to: (2.5, 18.5, 0), apex: 3, marks: true),
                .court(4.6, 5.1, from: (2.5, 18.5, 0), to: (3, 15.4, 1.8), apex: 0.6),
                .court(5.1, 6.3, from: (3, 15.4, 1.8), to: (13, 25.5, 0), apex: 3),
                .court(6.3, 6.7, from: (13, 25.5, 0), to: (13.5, 28.6, 1.8), apex: 0.6),
                .court(6.7, 7.9, from: (13.5, 28.6, 1.8), to: (10, 18.5, 0), apex: 3, marks: true),
            ]),
        ],
        captions: [
            Caption(0, 3.4, "Ball goes wide right: both partners shift right. The near player covers the line."),
            Caption(3.4, 6.4, "Ball goes left: shift left together, so the middle stays closed."),
            Caption(6.4, 9, "Middle ball: re-center. The forehand in the middle usually takes it. Call it!"),
        ]
    )
}()

private let stacking = Diagram(
    id: "stacking", title: "Stacking", duration: 7, stage: .fullCourt,
    elements: [
        moving("A1", .us, [(0, pt(14.5, -1.2)), (1.9, pt(14.5, -1.2)), (3.4, pt(5, 1.5))]),
        moving("A2", .us, [(0, pt(19, -2.6)), (1.9, pt(19, -2.6)), (3.0, pt(15, 1.5))]),
        still("B1", .them, pt(5, 45.6)),
        still("B2", .them, pt(15, 45.6)),
        text("Switch!", pt(10, 4.5), .highlight, 1.9, 3.6),
        arrow(pt(14.5, 1.2), pt(6, 3.5), .highlight, 1.9, 3.6, dashed: true),
        ball([
            .court(0.6, 1.8, from: (14.5, -0.4, 2), to: (6, 36, 0), apex: 6, marks: true),
        ]),
    ],
    captions: [
        Caption(0, 1.9, "Score is even, so A1 must serve from the right. A2 waits on the same side, just outside."),
        Caption(1.9, 3.6, "After the serve, A1 crosses to the left, their preferred side, and A2 takes the right."),
        Caption(3.6, 7, "Receiving works the same way: the correct receiver returns, then the partners switch."),
    ]
)

private let erne = Diagram(
    id: "erne", title: "The Erne", duration: 6, stage: .court(viewport: CGRect(x: -3, y: 8, width: 28, height: 30)),
    elements: [
        zone(CGRect(x: 0, y: 15, width: 20, height: 7), .bad, "No touching", 0.9, 2.2),
        moving("You", .us, [(0, pt(18.5, 14.2)), (0.9, pt(18.5, 14.2)), (1.25, pt(20.6, 15.1)), (1.55, pt(21.8, 17.6)), (1.95, pt(21.4, 20.6))]),
        still("P", .us, pt(6, 14.2)),
        still("O1", .them, pt(18.5, 29.9)),
        still("O2", .them, pt(6, 29.9)),
        text("Jump the corner", pt(23, 13), .highlight, 0.9, 1.8),
        text("Volley!", pt(24, 22), .good, 2.0, 6),
        ball([
            .court(0, 0.9, from: (6.5, 15.4, 1.8), to: (18.3, 28.6, 1.8), apex: 2),
            .court(0.9, 2.0, from: (18.3, 28.6, 1.8), to: (20.5, 20.9, 2.4), apex: 1.2),
            .court(2.0, 2.4, from: (20.5, 20.9, 2.4), to: (13, 26.5, 0), apex: 0, marks: true),
        ]),
    ],
    captions: [
        Caption(0, 0.9, "Watch for the opponent dinking down your sideline."),
        Caption(0.9, 2.0, "Jump over (or go around) the kitchen corner and land outside the court."),
        Caption(2.0, 6, "Volley before it bounces. Both feet are outside the kitchen, so it's legal."),
    ]
)

private let atp = Diagram(
    id: "atp", title: "Around the Post", duration: 6.5, stage: .court(viewport: CGRect(x: -3, y: 8, width: 30, height: 30)),
    elements: [
        moving("You", .us, [(0, pt(16.5, 14.2)), (0.9, pt(16.5, 14.2)), (2.3, pt(24.6, 14.6))]),
        still("P", .us, pt(6, 14.2)),
        still("O1", .them, pt(14, 29.9)),
        still("O2", .them, pt(5, 29.9)),
        text("Post", pt(21, 24), .neutral, 0, 6.5),
        text("Around, not over!", pt(25, 26), .good, 2.6, 6.5),
        ball([
            .court(0, 1.2, from: (5.5, 28.6, 1.8), to: (18.6, 18.2, 0), apex: 1.6, marks: true),
            .court(1.2, 2.4, from: (18.6, 18.2, 0), to: (24, 15.8, 1.2), apex: 0.8),
            .court(2.4, 3.2, from: (24, 15.8, 1.2), to: (17, 36, 0), apex: 0.3, bounce: "IN"),
        ]),
    ],
    captions: [
        Caption(0, 1.2, "A sharp angled ball bounces near your sideline..."),
        Caption(1.2, 2.4, "...and carries wide. Chase it outside the court, staying on your side."),
        Caption(2.4, 6.5, "Hit it around the outside of the net post. It can be lower than the net and still land in."),
    ]
)

// MARK: - Side-view technique diagrams

private let kitchenVolley = Diagram(
    id: "kitchen-volley", title: "Volley & the Kitchen", duration: 8, stage: closeUp(),
    elements: [
        zone(CGRect(x: 0, y: -0.4, width: 7, height: 0.8), .bad, nil, 5.6, 8),
        figure(.us, root: [(0, pt(-1.0, 0)), (3.9, pt(-1.0, 0)), (4.8, pt(0.25, 0))],
               poses: [(0, Poses.ready), (1.3, Poses.ready), (1.6, Poses.volleyReach), (2.4, Poses.ready),
                       (5.3, Poses.ready), (5.6, Poses.volleyReach), (6.4, Poses.ready)]),
        ball([
            .side(0.2, 1.6, from: (14.5, 3.5), to: (1.05, 4.6), apex: 0.8),
            .side(1.6, 2.6, from: (1.05, 4.6), to: (15, 1.5), apex: 1),
            .side(4.2, 5.6, from: (14.5, 3.5), to: (2.3, 4.6), apex: 0.8),
            .side(5.6, 6.6, from: (2.3, 4.6), to: (15, 1.5), apex: 1),
        ]),
        text("LEGAL: feet behind the line", pt(4, 6.8), .good, 1.6, 3.8),
        text("Paddle over the kitchen is fine", pt(4, 5.9), .neutral, 1.6, 3.8),
        text("FAULT: foot in the kitchen", pt(4, 6.8), .bad, 5.6, 8),
        text("Kitchen", pt(3.5, 0.7), .neutral),
    ],
    captions: [
        Caption(0, 3.9, "Both feet behind the kitchen line, so the volley is legal. Reaching over the kitchen is OK."),
        Caption(3.9, 8, "Step on or over the line while volleying and it's a fault, even if the volley is a winner."),
    ]
)

private let kitchenMomentum = Diagram(
    id: "kitchen-momentum", title: "Momentum Fault", duration: 6.5, stage: closeUp(),
    elements: [
        zone(CGRect(x: 0, y: -0.4, width: 7, height: 0.8), .bad, nil, 2.4, 6.5),
        figure(.us, root: [(0, pt(-1.0, 0)), (1.5, pt(-1.0, 0)), (2.4, pt(0.6, 0))],
               poses: [(0, Poses.ready), (1.15, Poses.ready), (1.4, Poses.volleyReach), (1.7, Poses.volleyReach), (2.4, Poses.stumble)]),
        ball([
            .side(0.1, 1.4, from: (14.5, 3.5), to: (1.05, 4.6), apex: 0.8),
            .side(1.4, 1.9, from: (1.05, 4.6), to: (11, 0), apex: 0.3, bounce: "1"),
            .side(1.9, 2.3, from: (11, 0), to: (13.5, 0), apex: 1.0, bounce: "2"),
        ]),
        text("Winner... ball is dead", pt(10.5, 4), .neutral, 2.0, 2.6),
        text("FAULT: momentum into the kitchen", pt(4.5, 6.8), .bad, 2.4, 6.5),
    ],
    captions: [
        Caption(0, 2.0, "A big volley close to the line..."),
        Caption(2.0, 6.5, "...but momentum carries you into the kitchen. That's still a fault, even after the ball is dead."),
    ]
)

private let readyStance = Diagram(
    id: "ready-stance", title: "Ready Position", duration: 6,
    stage: .side(viewport: CGRect(x: -3.2, y: -0.4, width: 8, height: 6.6), netX: nil, kitchenSpans: [], baselines: []),
    elements: [
        figure(.us, root: [(0, pt(0, 0))],
               poses: [(0, Poses.standing), (0.8, Poses.standing), (1.8, Poses.ready), (3.4, Poses.readyLow), (4.4, Poses.ready), (6, Poses.ready)]),
        text("Paddle up, in front", pt(2.9, 4.6), .highlight, 1.8, 6),
        text("Chest up, eyes forward", pt(-1.4, 5.8), .neutral, 2.2, 6),
        text("Knees bent", pt(2.3, 1.6), .good, 2.6, 6),
        text("Weight on balls of feet", pt(0.6, -0.15), .neutral, 3.0, 6),
    ],
    captions: [
        Caption(0, 1.8, "From standing tall..."),
        Caption(1.8, 6, "...drop into ready: feet wider than shoulders, knees bent, paddle up in front of your chest."),
    ]
)

private let splitStep = Diagram(
    id: "split-step", title: "Split Step", duration: 5.5,
    stage: .side(viewport: CGRect(x: -5, y: -0.5, width: 17, height: 7.5), netX: nil, kitchenSpans: [], baselines: []),
    elements: [
        figure(.us,
               root: [(0, pt(-4, 0)), (1.6, pt(-0.6, 0)), (1.85, pt(-0.3, 0.45)), (2.1, pt(0, 0)), (5.5, pt(0, 0))],
               poses: [(0, Poses.runA), (0.27, Poses.runB), (0.54, Poses.runA), (0.81, Poses.runB), (1.08, Poses.runA),
                       (1.35, Poses.runB), (1.6, Poses.ready), (2.1, Poses.readyLow), (2.9, Poses.readyLow),
                       (3.1, Poses.volleyReach), (3.8, Poses.ready)]),
        text("Opponent hits", pt(8.5, 5.8), .highlight, 1.7, 2.6),
        text("Hop!", pt(-0.3, 6.2), .highlight, 1.7, 2.2),
        text("Land wide & low", pt(0.2, -0.2), .good, 2.1, 3.0),
        ball([
            .side(1.8, 3.1, from: (11.5, 3.5), to: (1.75, 4.65), apex: 1.2),
            .side(3.1, 3.9, from: (1.75, 4.65), to: (12, 3), apex: 0.8),
        ]),
    ],
    captions: [
        Caption(0, 1.6, "Move forward toward the kitchen line..."),
        Caption(1.6, 2.2, "...and make a small hop just as your opponent hits."),
        Caption(2.2, 5.5, "Land balanced on the balls of your feet, ready to push off in any direction."),
    ]
)

private let serveMotion = Diagram(
    id: "serve-motion", title: "Legal Volley Serve", duration: 5,
    stage: .side(viewport: CGRect(x: -2.5, y: -0.4, width: 10, height: 6.6), netX: nil, kitchenSpans: [], baselines: [1.6]),
    elements: [
        .arrow(ArrowMark(from: pt(-2.2, 3.05), to: pt(5.2, 3.05), tone: .neutral, dashed: true, showsHead: false)),
        text("waist", pt(6.1, 3.05), .neutral),
        figure(.us, root: [(0, pt(0, 0))],
               poses: [(0, Poses.serveBack), (1.3, Poses.serveBack), (1.75, Poses.serveContact), (2.2, Poses.serveFollow),
                       (3.6, Poses.serveFollow), (5, Poses.serveBack)]),
        ball([
            .side(0, 1.4, from: (0.85, 3.1), to: (0.85, 3.1), apex: 0),
            .side(1.4, 1.75, from: (0.85, 3.1), to: (1.29, 2.33), apex: 0),
            .side(1.75, 3.0, from: (1.29, 2.33), to: (14, 0), apex: 2.5),
        ]),
        text("Paddle head below wrist", pt(3.4, 1.4), .good, 1.7, 3.0),
        text("Contact below waist", pt(3.4, 2.3), .good, 1.7, 3.0),
        text("Swing low → high", pt(3.4, 5.4), .highlight, 2.1, 3.8),
        text("Baseline", pt(1.6, -0.2), .neutral),
    ],
    captions: [
        Caption(0, 1.4, "Feet behind the baseline. Hold the ball out in front, around waist height."),
        Caption(1.4, 2.2, "At contact: paddle moving upward, paddle head below the wrist, ball below the waist."),
        Caption(2.2, 5, "Follow through low to high toward your target. Aim deep."),
    ]
)

private let dink = Diagram(
    id: "dink", title: "The Dink", duration: 4.2, stage: closeUp(minX: -2.5, maxX: 16.5, maxY: 6.5),
    elements: [
        figure(.us, root: [(0, pt(-0.6, 0))],
               poses: [(0, Poses.dinkReady), (0.35, Poses.dinkLift), (1.2, Poses.dinkReady), (4.2, Poses.dinkReady)]),
        figure(.them, facesRight: false, root: [(0, pt(14.6, 0))],
               poses: [(0, Poses.dinkReady), (2.1, Poses.dinkReady), (2.45, Poses.dinkLift), (3.3, Poses.dinkReady)]),
        ball([
            .side(0, 1.5, from: (0.92, 1.76), to: (10.6, 0), apex: 3.0, marks: true),
            .side(1.5, 2.1, from: (10.6, 0), to: (13.08, 1.76), apex: 0.5),
            .side(2.1, 3.6, from: (13.08, 1.76), to: (3.4, 0), apex: 3.0, marks: true),
            .side(3.6, 4.2, from: (3.4, 0), to: (0.92, 1.76), apex: 0.5),
        ]),
        text("Peak on your side", pt(4.4, 5.6), .highlight, 0.3, 1.5),
        text("Lands in their kitchen", pt(10.6, 2.6), .good, 1.3, 2.3),
    ],
    captions: [
        Caption(0, 1.5, "Low stance, firm wrist. Lift the ball from the shoulder, with no flick."),
        Caption(1.5, 4.2, "The arc peaks on your side and drops into their kitchen, so they can't attack it."),
    ]
)

private let volleyPunch = Diagram(
    id: "volley-punch", title: "Block & Punch Volley", duration: 4.4, stage: closeUp(minX: -3, maxX: 15),
    elements: [
        figure(.us, root: [(0, pt(-1.0, 0))],
               poses: [(0, Poses.ready), (0.6, Poses.ready), (0.75, Poses.punch), (1.3, Poses.ready),
                       (2.8, Poses.ready), (2.95, Poses.volleyReach), (3.5, Poses.ready)]),
        ball([
            .side(0, 0.75, from: (14.5, 3.8), to: (1.12, 4.7), apex: 0.2),
            .side(0.75, 1.4, from: (1.12, 4.7), to: (15, 2.0), apex: 0.4),
            .side(2.2, 2.95, from: (14.5, 3.8), to: (1.05, 4.6), apex: 0.2),
            .side(2.95, 4.0, from: (1.05, 4.6), to: (10.5, 0), apex: 0.8, marks: true),
        ]),
        text("Punch: short push", pt(5, 6.6), .highlight, 0.6, 2.0),
        text("Block: absorb, land it soft", pt(5, 6.6), .good, 2.8, 4.4),
    ],
    captions: [
        Caption(0, 2.0, "Paddle up and in front. Punch with a short forward push and no backswing."),
        Caption(2.0, 4.4, "Against a hard ball, just block: firm wrist, soft grip, aim for their kitchen."),
    ]
)

private let groundstroke = Diagram(
    id: "groundstroke", title: "Groundstroke", duration: 5,
    stage: .side(viewport: CGRect(x: -3, y: -0.5, width: 19, height: 8), netX: nil, kitchenSpans: [], baselines: []),
    elements: [
        figure(.us, root: [(0, pt(0, 0))],
               poses: [(0, Poses.ready), (0.5, Poses.ready), (1.1, Poses.backswing), (1.5, Poses.contactFront),
                       (1.85, Poses.followHigh), (3.0, Poses.followHigh), (3.8, Poses.ready)]),
        ball([
            .side(0, 1.0, from: (16, 3.5), to: (6, 0), apex: 1.2, marks: true),
            .side(1.0, 1.5, from: (6, 0), to: (1.8, 2.8), apex: 0.8),
            .side(1.5, 2.6, from: (1.8, 2.8), to: (16, 3), apex: 2.5),
        ]),
        text("Turn & short backswing", pt(-0.2, 6.6), .highlight, 0.6, 1.5),
        text("Contact in front", pt(3.6, 1.6), .good, 1.4, 2.4),
        text("Finish high to target", pt(3.2, 6.6), .highlight, 1.85, 3.4),
    ],
    captions: [
        Caption(0, 1.4, "Turn your shoulders early and use a short backswing."),
        Caption(1.4, 5, "Meet the ball out in front, then swing low to high and finish toward your target."),
    ]
)

private let thirdShotDrop = Diagram(
    id: "third-shot-drop", title: "Third-Shot Drop", duration: 7.2, stage: wideSide(),
    elements: [
        figure(.us, root: [(0, pt(-22.5, 0)), (1.9, pt(-22.5, 0)), (3.3, pt(-13, 0)), (3.45, pt(-12.8, 0.35)), (3.6, pt(-12.6, 0)),
                          (4.0, pt(-12.6, 0)), (5.4, pt(-7.9, 0))],
               poses: [(0, Poses.ready), (1.0, Poses.ready), (1.35, Poses.backswing), (1.6, Poses.contactFront), (1.9, Poses.followHigh),
                       (2.2, Poses.runA), (2.5, Poses.runB), (2.8, Poses.runA), (3.1, Poses.runB), (3.5, Poses.readyLow),
                       (4.2, Poses.runA), (4.6, Poses.runB), (5.4, Poses.dinkReady), (6.0, Poses.dinkReady), (6.3, Poses.dinkLift)]),
        figure(.them, facesRight: false, root: [(0, pt(7.8, 0))],
               poses: [(0, Poses.ready), (3.6, Poses.dinkReady), (4.2, Poses.dinkReady), (4.45, Poses.dinkLift), (5.0, Poses.ready)]),
        ball([
            .side(0, 1.2, from: (6.6, 4.5), to: (-17, 0), apex: 3, marks: true),
            .side(1.2, 1.6, from: (-17, 0), to: (-20.7, 2.8), apex: 0.6),
            .side(1.6, 3.6, from: (-20.7, 2.8), to: (4, 0), apex: 6, bounce: "kitchen"),
            .side(3.6, 4.2, from: (4, 0), to: (6.28, 1.76), apex: 0.5),
            .side(4.2, 5.7, from: (6.28, 1.76), to: (-4, 0), apex: 3, marks: true),
            .side(5.7, 6.3, from: (-4, 0), to: (-6.38, 1.76), apex: 0.5),
        ]),
        text("Soft arc, peak on your side", pt(-9, 9.3), .highlight, 1.9, 3.6),
        text("Move up while it's in the air", pt(-17, 7.5), .neutral, 2.0, 3.4),
        text("Split step", pt(-12.6, 6.6), .good, 3.3, 4.2),
    ],
    captions: [
        Caption(0, 1.6, "You're back at the baseline after the return. Get behind the ball early."),
        Caption(1.6, 3.6, "Lift a soft arc that peaks on your side and lands in their kitchen."),
        Caption(3.6, 7.2, "They must hit up, which gives you time to move to the kitchen line."),
    ]
)

private let drive = Diagram(
    id: "drive", title: "Drive, Then Drop", duration: 6.5, stage: wideSide(),
    elements: [
        figure(.us, root: [(0, pt(-22.5, 0)), (1.9, pt(-22.5, 0)), (3.3, pt(-14, 0)), (6.5, pt(-14, 0))],
               poses: [(0, Poses.ready), (1.0, Poses.ready), (1.35, Poses.backswing), (1.6, Poses.contactFront), (1.9, Poses.followHigh),
                       (2.3, Poses.runA), (2.7, Poses.runB), (3.3, Poses.dinkReady), (3.9, Poses.dinkReady), (4.2, Poses.dinkLift), (5, Poses.ready)]),
        figure(.them, facesRight: false, root: [(0, pt(7.8, 0))],
               poses: [(0, Poses.ready), (1.9, Poses.ready), (2.3, Poses.dinkReady), (2.7, Poses.dinkLift), (3.4, Poses.ready)]),
        ball([
            .side(0, 1.2, from: (6.6, 4.5), to: (-17, 0), apex: 3, marks: true),
            .side(1.2, 1.6, from: (-17, 0), to: (-20.7, 2.8), apex: 0.6),
            .side(1.6, 2.3, from: (-20.7, 2.8), to: (6.28, 1.9), apex: 2.6),
            .side(2.3, 3.5, from: (6.28, 1.9), to: (-10.5, 0), apex: 2.2, marks: true),
            .side(3.5, 3.9, from: (-10.5, 0), to: (-12.48, 1.76), apex: 0.6),
            .side(3.9, 5.5, from: (-12.48, 1.76), to: (3.5, 0), apex: 4.5, bounce: "drop"),
        ]),
        text("Drive: low & fast at their feet", pt(-6, 7.2), .highlight, 1.6, 2.6),
        text("Weak block", pt(-3, 5.5), .neutral, 2.3, 3.5),
        text("5th-shot drop", pt(-5, 8.6), .good, 3.9, 6.5),
    ],
    captions: [
        Caption(0, 2.3, "3rd-shot drive: brush up for topspin and keep it low over the net, aimed at their feet."),
        Caption(2.3, 3.9, "Their block comes back soft. Move up behind your drive."),
        Caption(3.9, 6.5, "Now drop it into the kitchen (5th shot) and keep moving to the line."),
    ]
)

private let lobOverhead = Diagram(
    id: "lob-overhead", title: "Lob & Overhead", duration: 6, stage: wideSide(maxY: 12.5),
    elements: [
        figure(.us, root: [(0, pt(-8, 0)), (0.6, pt(-8, 0)), (2.2, pt(-12.5, 0)), (3.6, pt(-12.5, 0)), (4.8, pt(-8, 0))],
               poses: [(0, Poses.dinkReady), (0.6, Poses.dinkReady), (1.0, Poses.overheadPrep), (2.15, Poses.overheadPrep),
                       (2.4, Poses.overheadHit), (2.7, Poses.overheadFollow), (3.6, Poses.ready)]),
        figure(.them, facesRight: false, root: [(0, pt(7.8, 0))],
               poses: [(0, Poses.dinkReady), (0.3, Poses.dinkReady), (0.55, Poses.followHigh), (1.4, Poses.ready)]),
        ball([
            .side(0.5, 2.4, from: (6.28, 1.76), to: (-11.51, 7.1), apex: 7),
            .side(2.4, 2.8, from: (-11.51, 7.1), to: (9.5, 0), apex: 0, bounce: "smash"),
        ]),
        text("Lob: over the backhand shoulder", pt(0, 12), .highlight, 0.5, 2.0),
        text("Turn, point, move back", pt(-16, 9.6), .neutral, 0.9, 2.3),
        text("Smash down at their feet", pt(-2, 9.6), .good, 2.4, 4),
    ],
    captions: [
        Caption(0, 2.2, "Opponent lobs. Turn sideways, point at the ball, and move back with crossover steps."),
        Caption(2.2, 6, "Hit it in front at full reach and snap it down toward their feet or the middle."),
    ]
)

// MARK: - Footwork diagrams

private let shuffleStep = Diagram(
    id: "shuffle-step", title: "Shuffle Step", duration: 5.6,
    stage: .footwork(viewport: CGRect(x: -2.6, y: -2, width: 8.6, height: 5), netLabelY: 2.5),
    elements: feet(
        left: (pt(-0.9, 0), [Step(1.0, 1.4, pt(0.6, 0)), Step(2.2, 2.6, pt(2.1, 0)), Step(3.0, 3.4, pt(0.6, 0)), Step(4.2, 4.6, pt(-0.9, 0))]),
        right: (pt(0.9, 0), [Step(0.4, 0.8, pt(2.4, 0)), Step(1.6, 2.0, pt(3.9, 0)), Step(3.6, 4.0, pt(2.4, 0)), Step(4.8, 5.2, pt(0.9, 0))])
    ) + [
        arrow(pt(-0.5, -1.4), pt(3.5, -1.4), .highlight, 0.3, 2.7),
        arrow(pt(3.5, -1.4), pt(-0.5, -1.4), .highlight, 2.9, 5.3),
        text("Hips square to the net", pt(1.5, 1.6), .good, 0, 5.6),
    ],
    captions: [
        Caption(0, 1.0, "The lead foot steps out toward the ball."),
        Caption(1.0, 2.8, "The trail foot follows. Never let your heels click together."),
        Caption(2.8, 5.6, "Same thing going back. Keep your hips and shoulders facing the net."),
    ]
)

private let crossoverStep = Diagram(
    id: "crossover-step", title: "Crossover Step", duration: 6,
    stage: .footwork(viewport: CGRect(x: -2.6, y: -2, width: 9.2, height: 5), netLabelY: 2.5),
    elements: feet(
        left: (pt(-0.9, 0), [Step(0.9, 1.5, pt(2.7, 0.45), angle: 65), Step(2.3, 2.6, pt(2.6, 0), angle: 0),
                             Step(3.4, 3.8, pt(1.1, 0)), Step(4.5, 4.9, pt(-0.9, 0))]),
        right: (pt(0.9, 0), [Step(0.4, 0.8, pt(1.4, 0.1), angle: 70), Step(1.6, 2.0, pt(4.2, 0.1), angle: 40),
                             Step(2.7, 3.0, pt(4.4, 0), angle: 0), Step(3.9, 4.3, pt(2.9, 0)), Step(5.0, 5.4, pt(0.9, 0))]),
        hipAngles: [(0, 0), (0.4, 0), (0.8, 55), (2.2, 55), (2.8, 0)]
    ) + [
        arrow(pt(-0.5, -1.4), pt(4.5, -1.4), .highlight, 0.3, 2.2),
        text("Square up & hit", pt(3.5, 1.7), .good, 2.6, 3.4),
        arrow(pt(4.5, -1.4), pt(-0.5, -1.4), .neutral, 3.3, 5.6, dashed: true),
    ],
    captions: [
        Caption(0, 0.9, "For a wide ball, open the lead foot toward it."),
        Caption(0.9, 2.2, "Cross the trail foot in front to cover ground fast."),
        Caption(2.2, 3.3, "Plant and square up to hit."),
        Caption(3.3, 6, "Recover toward the middle with shuffle steps."),
    ]
)

// MARK: - Drill setups

private let drillServeTargets = Diagram(
    id: "drill-serve-targets", title: "Drill Setup: Serve Targets", duration: 8, stage: .fullCourt,
    elements: [
        zone(CGRect(x: 0, y: 39, width: 10, height: 5), .good, "Target", 0, 4.4),
        zone(CGRect(x: 10, y: 39, width: 10, height: 5), .good, "Target", 4.4, 8),
        moving("S", .us, [(0, pt(15, -1.4)), (4.4, pt(15, -1.4)), (5.0, pt(5, -1.4))]),
        ball([
            .court(0.6, 1.9, from: (15, -0.4, 2), to: (5, 41.5, 0), apex: 7, bounce: "IN"),
            .court(2.6, 3.9, from: (15, -0.4, 2), to: (3.5, 42, 0), apex: 7, bounce: "IN"),
            .court(5.4, 6.7, from: (5, -0.4, 2), to: (15, 41.5, 0), apex: 7, bounce: "IN"),
        ]),
        text("Back third", pt(-2, 41.5), .good, 0, 8),
    ],
    captions: [
        Caption(0, 2.4, "Aim deep: the back third of the service court, about 3 feet inside the baseline."),
        Caption(2.4, 4.4, "Serve 10 from the right side and count how many land in the target."),
        Caption(4.4, 8, "Then switch to the left side and repeat."),
    ]
)

private let drillWallRally = Diagram(
    id: "drill-wall-rally", title: "Drill Setup: Wall Rally", duration: 5,
    stage: .side(viewport: CGRect(x: -3, y: -0.5, width: 15, height: 8), netX: nil, kitchenSpans: [], baselines: []),
    elements: [
        zone(CGRect(x: 10, y: 0, width: 0.7, height: 7.5), .neutral, nil, 0, 5),
        .arrow(ArrowMark(from: pt(8.6, 2.83), to: pt(10, 2.83), tone: .highlight, dashed: true, showsHead: false)),
        text("Net-height line", pt(8.2, 2.2), .highlight),
        text("Wall", pt(10.35, 7.0)),
        figure(.us, root: [(0, pt(0, 0))],
               poses: [(0, Poses.contactFront), (0.3, Poses.followHigh), (1.2, Poses.ready), (2.1, Poses.backswing), (2.5, Poses.contactFront),
                       (2.8, Poses.followHigh), (3.7, Poses.ready), (4.6, Poses.backswing), (5, Poses.contactFront)]),
        ball([
            .side(0, 0.9, from: (1.8, 2.8), to: (10, 4.0), apex: 0.6),
            .side(0.9, 1.9, from: (10, 4.0), to: (5, 0), apex: 0.4, marks: true),
            .side(1.9, 2.5, from: (5, 0), to: (1.8, 2.8), apex: 0.8),
            .side(2.5, 3.4, from: (1.8, 2.8), to: (10, 4.0), apex: 0.6),
            .side(3.4, 4.4, from: (10, 4.0), to: (5, 0), apex: 0.4),
            .side(4.4, 5.0, from: (5, 0), to: (1.8, 2.8), apex: 0.8),
        ]),
    ],
    captions: [
        Caption(0, 2.5, "Stand about 10 feet from a wall and mark a line at net height, 34 inches."),
        Caption(2.5, 5, "Hit soft forehands above the line, letting the ball bounce once each time."),
    ]
)

private let drillCoopRally = Diagram(
    id: "drill-coop-rally", title: "Drill Setup: Cooperative Rally", duration: 9, stage: .fullCourt,
    elements: [
        moving("A", .us, [(0, pt(10, -1.5)), (4.6, pt(10, -1.5)), (5.2, pt(15, -1.5))]),
        moving("B", .them, [(0, pt(10, 45.5)), (4.6, pt(10, 45.5)), (5.2, pt(5, 45.5))]),
        ball([
            .court(0, 1.4, from: (10, -0.5, 2.2), to: (10, 36, 0), apex: 7, marks: true),
            .court(1.4, 1.9, from: (10, 36, 0), to: (10, 44.5, 2.2), apex: 1.2),
            .court(1.9, 3.3, from: (10, 44.5, 2.2), to: (10, 8, 0), apex: 7, marks: true),
            .court(3.3, 3.8, from: (10, 8, 0), to: (10, -0.5, 2.2), apex: 1.2),
            .court(5.4, 6.8, from: (15, -0.5, 2.2), to: (6, 36, 0), apex: 7, marks: true),
            .court(6.8, 7.3, from: (6, 36, 0), to: (5, 44.5, 2.2), apex: 1.2),
            .court(7.3, 8.7, from: (5, 44.5, 2.2), to: (14, 8, 0), apex: 7, marks: true),
        ]),
    ],
    captions: [
        Caption(0, 2.2, "Both players start at the baseline. Rally down the middle at medium pace and let every ball bounce."),
        Caption(2.2, 4.6, "Count your shots out loud as a team."),
        Caption(4.6, 9, "Once you reach 10, rally cross-court only."),
    ]
)

private let drillCrosscourtDink = Diagram(
    id: "drill-crosscourt-dink", title: "Drill Setup: Cross-Court Dinking", duration: 8.4, stage: .fullCourt,
    elements: [
        zone(CGRect(x: 0, y: 15, width: 20, height: 7), .good, nil, 0, 8.4),
        zone(CGRect(x: 0, y: 22, width: 20, height: 7), .good, nil, 0, 8.4),
        still("A1", .us, pt(15, 14.2)),
        still("A2", .us, pt(5, 14.2)),
        still("O1", .them, pt(5, 29.8)),
        still("O2", .them, pt(15, 29.8)),
        text("Toes behind the line", pt(10, 11.5), .highlight, 0, 2.8),
        ball([
            .court(0, 1.5, from: (14.6, 15.4, 1.8), to: (7, 24.5, 0), apex: 3, marks: true),
            .court(1.5, 2.1, from: (7, 24.5, 0), to: (5.6, 28.6, 1.8), apex: 0.6),
            .court(2.1, 3.6, from: (5.6, 28.6, 1.8), to: (13, 19.5, 0), apex: 3, marks: true),
            .court(3.6, 4.2, from: (13, 19.5, 0), to: (14.6, 15.4, 1.8), apex: 0.6),
            .court(4.2, 5.7, from: (14.6, 15.4, 1.8), to: (7.5, 25, 0), apex: 3),
            .court(5.7, 6.3, from: (7.5, 25, 0), to: (5.6, 28.6, 1.8), apex: 0.6),
            .court(6.3, 7.8, from: (5.6, 28.6, 1.8), to: (12.5, 19, 0), apex: 3),
            .court(7.8, 8.4, from: (12.5, 19, 0), to: (14.6, 15.4, 1.8), apex: 0.6),
        ]),
    ],
    captions: [
        Caption(0, 2.8, "Stand diagonally across from your partner, toes just behind the kitchen line."),
        Caption(2.8, 5.6, "Dink cross-court only. Every ball must land in the kitchen."),
        Caption(5.6, 8.4, "Stay low, and count how many you hit in a row."),
    ]
)

private let drillSkinnySingles = Diagram(
    id: "drill-skinny-singles", title: "Drill Setup: Skinny Singles", duration: 8, stage: .fullCourt,
    elements: [
        zone(CGRect(x: 0, y: 0, width: 10, height: 22), .bad, "Out", 0, 8),
        zone(CGRect(x: 10, y: 22, width: 10, height: 22), .bad, "Out", 0, 8),
        .arrow(ArrowMark(from: pt(10, 15), to: pt(10, 29), tone: .highlight, dashed: true, showsHead: false)),
        text("Extra line", pt(-2, 22), .highlight, 1.8, 8),
        still("A", .us, pt(15, -1.4)),
        still("B", .them, pt(5, 45.6)),
        ball([
            .court(0.8, 2.1, from: (15, -0.4, 2), to: (5, 38, 0), apex: 7, marks: true),
            .court(2.1, 2.6, from: (5, 38, 0), to: (5, 44.5, 2.2), apex: 1.2),
            .court(2.6, 4.2, from: (5, 44.5, 2.2), to: (14, 9, 0), apex: 7, marks: true),
            .court(4.2, 4.7, from: (14, 9, 0), to: (15, -0.4, 2.2), apex: 1.2),
            .court(4.7, 6.4, from: (15, -0.4, 2.2), to: (7, 26, 0), apex: 6, marks: true),
        ]),
    ],
    captions: [
        Caption(0, 1.8, "Mini-singles uses only half the court, chosen by each player's score."),
        Caption(1.8, 4.7, "Even score means the right half. An extra line extends the centerline through the kitchen."),
        Caption(4.7, 8, "Play to 11 with rally scoring, and win with patient dinks and drops."),
    ]
)

private let drillDropLadder: Diagram = {
    let stations: [Double] = [14.2, 10, 5, -1]
    var flights: [Flight] = []
    var hitterKeys: [(Double, CGPoint)] = []
    for (i, y) in stations.enumerated() {
        let t = Double(i) * 2.4
        hitterKeys.append((t, pt(10, y)))
        hitterKeys.append((t + 2.2, pt(10, y)))
        flights.append(.court(t, t + 0.8, from: (10, 28.6, 1.8), to: (10, y + 5, 0), apex: 2))
        flights.append(.court(t + 0.8, t + 1.1, from: (10, y + 5, 0), to: (10.4, y + 1.2, 1.8), apex: 0.6))
        flights.append(.court(t + 1.1, t + 2.2, from: (10.4, y + 1.2, 1.8), to: (10.5, 25.5, 0), apex: 2 + (14.2 - y) * 0.3, bounce: "drop"))
    }
    return Diagram(
        id: "drill-drop-ladder", title: "Drill Setup: Drop Ladder", duration: 10, stage: .fullCourt,
        elements: [
            zone(CGRect(x: 0, y: 22, width: 20, height: 7), .good, "Drop target", 0, 10),
            still("F", .them, pt(10, 29.8)),
            .player(PlayerMark(label: "H", team: .us, position: Track(hitterKeys))),
            .ball(BallPath(flights: flights)),
            text("Step back", pt(-2, 10), .highlight, 2.2, 7.4),
        ],
        captions: [
            Caption(0, 2.4, "Start at the kitchen line. The feeder sends easy balls, and you drop them into the kitchen."),
            Caption(2.4, 4.8, "After 3 good drops in a row, take a step back."),
            Caption(4.8, 7.2, "Keep moving back. The farther away you are, the more arc you need."),
            Caption(7.2, 10, "Finish at the baseline. That's a real third-shot drop."),
        ]
    )
}()

private let drillVolleyHands: Diagram = {
    var flights: [Flight] = []
    var usPoses: [(Double, Pose)] = [(0, Poses.volleyReach)]
    var themPoses: [(Double, Pose)] = [(0, Poses.ready)]
    for i in 0..<8 {
        let t = Double(i) * 0.55
        let outbound = i.isMultiple(of: 2)
        flights.append(.side(t, t + 0.55, from: outbound ? (1.04, 4.65) : (12.96, 4.65), to: outbound ? (12.96, 4.65) : (1.04, 4.65), apex: 0.3))
        let contact = t + 0.55
        if outbound {
            themPoses += [(contact - 0.15, Poses.ready), (contact, Poses.volleyReach), (contact + 0.2, Poses.ready)]
        } else {
            usPoses += [(contact - 0.15, Poses.ready), (contact, Poses.volleyReach), (contact + 0.2, Poses.ready)]
        }
    }
    usPoses.insert((0.2, Poses.ready), at: 1)
    return Diagram(
        id: "drill-volley-hands", title: "Drill Setup: Volley Hands", duration: 4.4, stage: closeUp(minX: -3, maxX: 17),
        elements: [
            figure(.us, root: [(0, pt(-1.0, 0))], poses: usPoses),
            figure(.them, facesRight: false, root: [(0, pt(15, 0))], poses: themPoses),
            .ball(BallPath(flights: flights)),
            text("Paddle up, compact swing", pt(7, 6.8), .highlight),
        ],
        captions: [
            Caption(0, 2.2, "Both players stand a step behind the kitchen line, paddles up in front."),
            Caption(2.2, 4.4, "Volley back and forth without letting the ball bounce. Keep the swing short."),
        ]
    )
}()

private let drillSpeedupCounter = Diagram(
    id: "drill-speedup-counter", title: "Drill Setup: Speed-Up & Counter", duration: 6, stage: closeUp(minX: -2.5, maxX: 16.5),
    elements: [
        figure(.us, root: [(0, pt(-0.6, 0))],
               poses: [(0, Poses.dinkReady), (0.35, Poses.dinkLift), (1.2, Poses.ready), (2.3, Poses.ready), (2.5, Poses.punch), (3.0, Poses.ready)]),
        figure(.them, facesRight: false, root: [(0, pt(14.6, 0))],
               poses: [(0, Poses.ready), (1.9, Poses.ready), (2.1, Poses.punch), (2.6, Poses.ready)]),
        ball([
            .side(0, 1.5, from: (0.92, 1.76), to: (11.2, 0), apex: 3.6, marks: true),
            .side(1.5, 2.1, from: (11.2, 0), to: (12.5, 4.7), apex: 1.2),
            .side(2.1, 2.5, from: (12.5, 4.7), to: (1.5, 4.3), apex: 0),
            .side(2.5, 3.1, from: (1.5, 4.3), to: (12.2, 0), apex: 0.2, bounce: "feet"),
        ]),
        text("Popped up!", pt(11, 6.2), .bad, 1.3, 2.1),
        text("Above net height: attack the hip", pt(7, 6.9), .highlight, 2.0, 2.6),
        text("Block or counter, paddle in front", pt(6, 6.9), .good, 2.6, 6),
    ],
    captions: [
        Caption(0, 1.6, "Dink until someone gives you a ball above net height."),
        Caption(1.6, 2.5, "That player speeds it up at the opponent's paddle-side hip."),
        Caption(2.5, 6, "Defend with a compact block or counter aimed at their feet."),
    ]
)

private let drillPressureStart = Diagram(
    id: "drill-pressure-start", title: "Drill Setup: Pressure Points", duration: 6.5, stage: .fullCourt,
    elements: [
        still("A1", .us, pt(15, -1.4)),
        still("A2", .us, pt(5, -1.4)),
        still("B1", .them, pt(5, 45.6)),
        still("B2", .them, pt(15, 45.6)),
        text("8-8-2", pt(-2.2, 22), .highlight),
        text("Breathe out · cue word", pt(10, 6), .good, 2.2, 4.2),
        ball([
            .court(4.2, 5.4, from: (15, -0.4, 2), to: (6, 37, 0), apex: 7, marks: true),
        ]),
    ],
    captions: [
        Caption(0, 2.2, "Start every game at 8-8-2 to practice close endings."),
        Caption(2.2, 4.2, "Before every point, breathe out slowly and say your cue word."),
        Caption(4.2, 6.5, "Play to 11, win by 2, and count each player's unforced errors."),
    ]
)
