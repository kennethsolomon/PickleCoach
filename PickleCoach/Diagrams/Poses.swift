import CoreGraphics

/// Side-view body poses in feet, root at the ground under the hips, facing +x.
enum Poses {
    static let standing = Pose(
        head: pt(0.05, 5.45), neck: pt(0, 4.85), hip: pt(0, 3.1),
        kneeFront: pt(0.2, 1.6), footFront: pt(0.3, 0), kneeBack: pt(-0.15, 1.6), footBack: pt(-0.3, 0),
        elbowPaddle: pt(0.25, 3.95), handPaddle: pt(0.55, 3.4), elbowFree: pt(-0.15, 3.95), handFree: pt(-0.05, 3.25),
        paddleAngle: 70
    )

    static let ready = Pose(
        head: pt(0.45, 4.95), neck: pt(0.3, 4.4), hip: pt(-0.15, 2.7),
        kneeFront: pt(0.55, 1.45), footFront: pt(0.55, 0), kneeBack: pt(0.1, 1.4), footBack: pt(-0.55, 0),
        elbowPaddle: pt(0.65, 3.6), handPaddle: pt(1.15, 3.75), elbowFree: pt(0.45, 3.55), handFree: pt(0.9, 3.5),
        paddleAngle: 80
    )

    static let readyLow = Pose(
        head: pt(0.5, 4.75), neck: pt(0.33, 4.2), hip: pt(-0.2, 2.5),
        kneeFront: pt(0.62, 1.35), footFront: pt(0.6, 0), kneeBack: pt(0.12, 1.3), footBack: pt(-0.6, 0),
        elbowPaddle: pt(0.68, 3.45), handPaddle: pt(1.18, 3.6), elbowFree: pt(0.48, 3.4), handFree: pt(0.92, 3.35),
        paddleAngle: 80
    )

    static let runA = Pose(
        head: pt(0.6, 5.3), neck: pt(0.45, 4.75), hip: pt(0.1, 3.0),
        kneeFront: pt(0.75, 2.0), footFront: pt(0.6, 0.7), kneeBack: pt(-0.2, 1.5), footBack: pt(-0.6, 0.1),
        elbowPaddle: pt(0.7, 3.9), handPaddle: pt(1.1, 4.0), elbowFree: pt(-0.1, 3.9), handFree: pt(0.1, 3.4),
        paddleAngle: 80
    )

    static let runB = Pose(
        head: pt(0.6, 5.3), neck: pt(0.45, 4.75), hip: pt(0.1, 3.0),
        kneeFront: pt(0.35, 1.5), footFront: pt(0.7, 0.05), kneeBack: pt(0.55, 2.0), footBack: pt(-0.2, 0.9),
        elbowPaddle: pt(0.6, 3.85), handPaddle: pt(1.0, 3.95), elbowFree: pt(0.2, 3.85), handFree: pt(0.5, 3.4),
        paddleAngle: 80
    )

    static let volleyReach = Pose(
        head: pt(0.55, 4.95), neck: pt(0.38, 4.4), hip: pt(-0.12, 2.7),
        kneeFront: pt(0.58, 1.45), footFront: pt(0.55, 0), kneeBack: pt(0.1, 1.4), footBack: pt(-0.55, 0),
        elbowPaddle: pt(1.0, 3.8), handPaddle: pt(1.75, 3.85), elbowFree: pt(0.4, 3.6), handFree: pt(0.75, 3.4),
        paddleAngle: 70
    )

    static let punch = Pose(
        head: pt(0.6, 4.95), neck: pt(0.42, 4.4), hip: pt(-0.1, 2.7),
        kneeFront: pt(0.6, 1.45), footFront: pt(0.55, 0), kneeBack: pt(0.1, 1.4), footBack: pt(-0.55, 0),
        elbowPaddle: pt(1.2, 3.9), handPaddle: pt(1.9, 3.9), elbowFree: pt(0.4, 3.6), handFree: pt(0.75, 3.4),
        paddleAngle: 75
    )

    static let stumble = Pose(
        head: pt(1.3, 4.5), neck: pt(1.0, 4.0), hip: pt(0.2, 2.7),
        kneeFront: pt(1.0, 1.3), footFront: pt(1.2, 0), kneeBack: pt(-0.1, 1.2), footBack: pt(-0.6, 0.3),
        elbowPaddle: pt(1.5, 3.3), handPaddle: pt(2.0, 3.0), elbowFree: pt(1.2, 3.3), handFree: pt(1.6, 2.8),
        paddleAngle: 40
    )

    static let serveBack = Pose(
        head: pt(0.1, 5.3), neck: pt(0, 4.75), hip: pt(-0.1, 3.0),
        kneeFront: pt(0.4, 1.55), footFront: pt(0.6, 0), kneeBack: pt(-0.3, 1.5), footBack: pt(-0.6, 0),
        elbowPaddle: pt(-0.2, 3.7), handPaddle: pt(-0.7, 2.6), elbowFree: pt(0.4, 3.8), handFree: pt(0.75, 3.1),
        paddleAngle: -120
    )

    static let serveContact = Pose(
        head: pt(0.15, 5.3), neck: pt(0.05, 4.75), hip: pt(-0.05, 3.0),
        kneeFront: pt(0.45, 1.55), footFront: pt(0.6, 0), kneeBack: pt(-0.25, 1.5), footBack: pt(-0.6, 0),
        elbowPaddle: pt(0.15, 3.6), handPaddle: pt(0.55, 2.75), elbowFree: pt(0.4, 3.75), handFree: pt(0.7, 3.2),
        paddleAngle: -30
    )

    static let serveFollow = Pose(
        head: pt(0.25, 5.3), neck: pt(0.1, 4.75), hip: pt(0, 3.0),
        kneeFront: pt(0.45, 1.55), footFront: pt(0.6, 0), kneeBack: pt(-0.1, 1.5), footBack: pt(-0.3, 0.2),
        elbowPaddle: pt(0.5, 4.1), handPaddle: pt(0.9, 4.6), elbowFree: pt(0.2, 3.8), handFree: pt(0.3, 3.2),
        paddleAngle: 60
    )

    static let dinkReady = Pose(
        head: pt(0.6, 4.6), neck: pt(0.4, 4.05), hip: pt(-0.2, 2.45),
        kneeFront: pt(0.6, 1.3), footFront: pt(0.5, 0), kneeBack: pt(-0.1, 1.25), footBack: pt(-0.8, 0),
        elbowPaddle: pt(0.8, 3.2), handPaddle: pt(1.1, 2.5), elbowFree: pt(0.3, 3.3), handFree: pt(0.6, 3.0),
        paddleAngle: -60
    )

    static let dinkLift = Pose(
        head: pt(0.6, 4.65), neck: pt(0.4, 4.1), hip: pt(-0.2, 2.5),
        kneeFront: pt(0.6, 1.3), footFront: pt(0.5, 0), kneeBack: pt(-0.1, 1.25), footBack: pt(-0.8, 0),
        elbowPaddle: pt(0.85, 3.3), handPaddle: pt(1.25, 2.75), elbowFree: pt(0.3, 3.3), handFree: pt(0.6, 3.0),
        paddleAngle: -25
    )

    static let overheadPrep = Pose(
        head: pt(-0.1, 5.4), neck: pt(-0.1, 4.8), hip: pt(-0.1, 3.1),
        kneeFront: pt(0.3, 1.6), footFront: pt(0.5, 0), kneeBack: pt(-0.4, 1.6), footBack: pt(-0.6, 0),
        elbowPaddle: pt(-0.5, 5.0), handPaddle: pt(-0.4, 5.6), elbowFree: pt(0.3, 5.2), handFree: pt(0.6, 6.0),
        paddleAngle: 150
    )

    static let overheadHit = Pose(
        head: pt(0.1, 5.4), neck: pt(0, 4.8), hip: pt(-0.05, 3.1),
        kneeFront: pt(0.35, 1.6), footFront: pt(0.5, 0), kneeBack: pt(-0.35, 1.6), footBack: pt(-0.6, 0),
        elbowPaddle: pt(0.3, 5.6), handPaddle: pt(0.7, 6.3), elbowFree: pt(0.2, 4.4), handFree: pt(0.1, 3.8),
        paddleAngle: 70
    )

    static let overheadFollow = Pose(
        head: pt(0.3, 5.3), neck: pt(0.2, 4.75), hip: pt(0, 3.05),
        kneeFront: pt(0.4, 1.6), footFront: pt(0.5, 0), kneeBack: pt(-0.2, 1.55), footBack: pt(-0.4, 0.2),
        elbowPaddle: pt(0.5, 4.4), handPaddle: pt(0.9, 3.6), elbowFree: pt(0.0, 4.2), handFree: pt(-0.2, 3.5),
        paddleAngle: -40
    )

    static let backswing = Pose(
        head: pt(0.15, 5.1), neck: pt(0.05, 4.55), hip: pt(-0.1, 2.9),
        kneeFront: pt(0.45, 1.5), footFront: pt(0.6, 0), kneeBack: pt(-0.25, 1.45), footBack: pt(-0.6, 0),
        elbowPaddle: pt(-0.4, 3.6), handPaddle: pt(-0.9, 3.0), elbowFree: pt(0.5, 3.9), handFree: pt(0.95, 3.7),
        paddleAngle: -160
    )

    static let contactFront = Pose(
        head: pt(0.3, 5.1), neck: pt(0.2, 4.55), hip: pt(-0.05, 2.9),
        kneeFront: pt(0.5, 1.5), footFront: pt(0.6, 0), kneeBack: pt(-0.2, 1.45), footBack: pt(-0.6, 0),
        elbowPaddle: pt(0.4, 3.4), handPaddle: pt(0.95, 2.8), elbowFree: pt(0.2, 3.9), handFree: pt(0.0, 3.4),
        paddleAngle: 0
    )

    static let followHigh = Pose(
        head: pt(0.35, 5.15), neck: pt(0.25, 4.6), hip: pt(0, 2.95),
        kneeFront: pt(0.5, 1.5), footFront: pt(0.6, 0), kneeBack: pt(-0.1, 1.5), footBack: pt(-0.4, 0.2),
        elbowPaddle: pt(0.6, 4.4), handPaddle: pt(0.8, 5.2), elbowFree: pt(0.0, 4.0), handFree: pt(-0.3, 3.5),
        paddleAngle: 110
    )
}
