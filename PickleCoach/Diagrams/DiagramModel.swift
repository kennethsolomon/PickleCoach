import CoreGraphics
import Foundation

protocol Interpolatable {
    static func interpolate(_ a: Self, _ b: Self, _ u: Double) -> Self
}

extension Double: Interpolatable {
    static func interpolate(_ a: Double, _ b: Double, _ u: Double) -> Double { a + (b - a) * u }
}

extension CGPoint: Interpolatable {
    static func interpolate(_ a: CGPoint, _ b: CGPoint, _ u: Double) -> CGPoint {
        CGPoint(x: Double.interpolate(a.x, b.x, u), y: Double.interpolate(a.y, b.y, u))
    }
}

func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }

enum Easing {
    case linear
    case smooth

    func apply(_ u: Double) -> Double {
        switch self {
        case .linear: u
        case .smooth: u * u * (3 - 2 * u)
        }
    }
}

struct Track<Value: Interpolatable> {
    struct Key {
        let time: Double
        let value: Value
    }

    let keys: [Key]
    let easing: Easing

    init(_ pairs: [(Double, Value)], easing: Easing = .smooth) {
        precondition(!pairs.isEmpty, "A Track needs at least one keyframe")
        keys = pairs.map { Key(time: $0.0, value: $0.1) }.sorted { $0.time < $1.time }
        self.easing = easing
    }

    init(constant value: Value) {
        self.init([(0, value)])
    }

    func value(at time: Double) -> Value {
        let first = keys[0]
        if time <= first.time { return first.value }
        for (a, b) in zip(keys, keys.dropFirst()) where time <= b.time {
            let span = b.time - a.time
            guard span > 0 else { return b.value }
            return Value.interpolate(a.value, b.value, easing.apply((time - a.time) / span))
        }
        return keys[keys.count - 1].value
    }
}

struct TimeWindow {
    let start: Double
    let end: Double

    init(_ start: Double, _ end: Double) {
        self.start = start
        self.end = end
    }

    func contains(_ time: Double) -> Bool { time >= start && time <= end }
}

struct Caption {
    let window: TimeWindow
    let text: String

    init(_ start: Double, _ end: Double, _ text: String) {
        window = TimeWindow(start, end)
        self.text = text
    }
}

enum Tone {
    case neutral
    case good
    case bad
    case highlight
}

enum TeamColor {
    case us
    case them
}

/// Court stage coordinates are in feet: x runs across the 20 ft width, y runs along the 44 ft length (net at y = 22).
/// Side stage coordinates are in feet: x horizontal, y height above ground.
/// Footwork stage coordinates are a top-down view in feet: y points toward the net.
enum Stage {
    case court(viewport: CGRect)
    case side(viewport: CGRect, netX: Double?, kitchenSpans: [ClosedRange<Double>], baselines: [Double])
    case footwork(viewport: CGRect, netLabelY: Double?)

    static let fullCourt = Stage.court(viewport: CGRect(x: -3, y: -4, width: 26, height: 52))

    var aspectRatio: Double {
        switch self {
        case .court(let vp): vp.height / vp.width
        case .side(let vp, _, _, _), .footwork(let vp, _): vp.width / vp.height
        }
    }
}

struct Flight {
    let start: Double
    let end: Double
    let from: CGPoint
    let to: CGPoint
    let fromHeight: Double
    let toHeight: Double
    let apex: Double
    let bounceLabel: String?
    let marksBounce: Bool

    /// Court flight: positions are court (x, y) in feet; heights in feet.
    static func court(_ start: Double, _ end: Double,
                      from: (Double, Double, Double), to: (Double, Double, Double),
                      apex: Double, bounce: String? = nil, marks: Bool = false) -> Flight {
        Flight(start: start, end: end, from: pt(from.0, from.1), to: pt(to.0, to.1),
               fromHeight: from.2, toHeight: to.2, apex: apex, bounceLabel: bounce, marksBounce: marks || bounce != nil)
    }

    /// Side flight: positions are (x, height) in feet.
    static func side(_ start: Double, _ end: Double,
                     from: (Double, Double), to: (Double, Double),
                     apex: Double, bounce: String? = nil, marks: Bool = false) -> Flight {
        Flight(start: start, end: end, from: pt(from.0, 0), to: pt(to.0, 0),
               fromHeight: from.1, toHeight: to.1, apex: apex, bounceLabel: bounce, marksBounce: marks || bounce != nil)
    }

    func state(atProgress u: Double) -> (ground: CGPoint, height: Double) {
        let ground = CGPoint.interpolate(from, to, u)
        let height = Double.interpolate(fromHeight, toHeight, u) + 4 * apex * u * (1 - u)
        return (ground, height)
    }
}

struct BallPath {
    let flights: [Flight]

    enum Position {
        case hidden
        case visible(ground: CGPoint, height: Double, activeFlight: Flight?)
    }

    func position(at time: Double) -> Position {
        guard let first = flights.first, time >= first.start else { return .hidden }
        var last = first
        for flight in flights {
            if time < flight.start { break }
            if time <= flight.end {
                let span = flight.end - flight.start
                let u = span > 0 ? (time - flight.start) / span : 1
                let s = flight.state(atProgress: u)
                return .visible(ground: s.ground, height: s.height, activeFlight: flight)
            }
            last = flight
        }
        return .visible(ground: last.to, height: last.toHeight, activeFlight: nil)
    }
}

struct PlayerMark {
    let label: String
    let team: TeamColor
    let position: Track<CGPoint>
    var window: TimeWindow? = nil
}

struct ZoneMark {
    let rect: CGRect
    let tone: Tone
    let label: String?
    var window: TimeWindow? = nil
}

struct ArrowMark {
    let from: CGPoint
    let to: CGPoint
    let tone: Tone
    var dashed: Bool = false
    var showsHead: Bool = true
    var window: TimeWindow? = nil
}

struct LabelMark {
    let text: String
    let at: CGPoint
    let tone: Tone
    var window: TimeWindow? = nil
}

struct LinkMark {
    let a: Track<CGPoint>
    let b: Track<CGPoint>
    let label: String?
}

enum FootSide {
    case left
    case right
}

struct FootMark {
    let side: FootSide
    let position: Track<CGPoint>
    let angle: Track<Double>
    let lift: Track<Double>
}

struct HipsMark {
    let left: Track<CGPoint>
    let right: Track<CGPoint>
    let angle: Track<Double>
}

struct Pose: Interpolatable {
    var head: CGPoint
    var neck: CGPoint
    var hip: CGPoint
    var kneeFront: CGPoint
    var footFront: CGPoint
    var kneeBack: CGPoint
    var footBack: CGPoint
    var elbowPaddle: CGPoint
    var handPaddle: CGPoint
    var elbowFree: CGPoint
    var handFree: CGPoint
    /// Degrees from +x (facing direction), counter-clockwise.
    var paddleAngle: Double

    static func interpolate(_ a: Pose, _ b: Pose, _ u: Double) -> Pose {
        Pose(
            head: .interpolate(a.head, b.head, u),
            neck: .interpolate(a.neck, b.neck, u),
            hip: .interpolate(a.hip, b.hip, u),
            kneeFront: .interpolate(a.kneeFront, b.kneeFront, u),
            footFront: .interpolate(a.footFront, b.footFront, u),
            kneeBack: .interpolate(a.kneeBack, b.kneeBack, u),
            footBack: .interpolate(a.footBack, b.footBack, u),
            elbowPaddle: .interpolate(a.elbowPaddle, b.elbowPaddle, u),
            handPaddle: .interpolate(a.handPaddle, b.handPaddle, u),
            elbowFree: .interpolate(a.elbowFree, b.elbowFree, u),
            handFree: .interpolate(a.handFree, b.handFree, u),
            paddleAngle: .interpolate(a.paddleAngle, b.paddleAngle, u)
        )
    }
}

struct FigureMark {
    let team: TeamColor
    let facesRight: Bool
    let root: Track<CGPoint>
    let pose: Track<Pose>
}

enum DiagramElement {
    case zone(ZoneMark)
    case arrow(ArrowMark)
    case link(LinkMark)
    case player(PlayerMark)
    case foot(FootMark)
    case hips(HipsMark)
    case figure(FigureMark)
    case ball(BallPath)
    case label(LabelMark)
}

struct Diagram: Identifiable {
    let id: String
    let title: String
    let duration: Double
    let stage: Stage
    let elements: [DiagramElement]
    let captions: [Caption]

    func caption(at time: Double) -> String? {
        captions.first { $0.window.contains(time) }?.text
    }
}
