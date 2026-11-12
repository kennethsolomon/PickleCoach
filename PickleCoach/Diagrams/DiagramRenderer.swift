import SwiftUI

enum DiagramPalette {
    static let background = Color(red: 0.08, green: 0.12, blue: 0.18)
    static let surround = Color(red: 0.16, green: 0.36, blue: 0.27)
    static let court = Color(red: 0.15, green: 0.38, blue: 0.62)
    static let kitchen = Color(red: 0.24, green: 0.50, blue: 0.74)
    static let line = Color.white
    static let net = Color(white: 0.92)
    static let ball = Color(red: 0.86, green: 0.98, blue: 0.22)
    static let us = Color(red: 1.0, green: 0.62, blue: 0.18)
    static let them = Color(red: 0.78, green: 0.45, blue: 1.0)
    static let good = Color(red: 0.32, green: 0.90, blue: 0.45)
    static let bad = Color(red: 1.0, green: 0.33, blue: 0.33)
    static let highlight = Color(red: 1.0, green: 0.86, blue: 0.25)
    static let neutral = Color.white
    static let ground = Color(red: 0.20, green: 0.28, blue: 0.36)
    static let figure = Color(white: 0.96)
    static let figureBack = Color(white: 0.62)

    static func tone(_ tone: Tone) -> Color {
        switch tone {
        case .neutral: neutral
        case .good: good
        case .bad: bad
        case .highlight: highlight
        }
    }

    static func team(_ team: TeamColor) -> Color {
        switch team {
        case .us: us
        case .them: them
        }
    }
}

struct StageMapper {
    let stage: Stage
    let size: CGSize
    let scale: Double
    let offset: CGPoint

    init(stage: Stage, size: CGSize) {
        self.stage = stage
        self.size = size
        let (w, h): (Double, Double) = switch stage {
        case .court(let vp): (vp.height, vp.width)
        case .side(let vp, _, _, _), .footwork(let vp, _): (vp.width, vp.height)
        }
        let s = min(size.width / w, size.height / h)
        scale = s
        offset = CGPoint(x: (size.width - w * s) / 2, y: (size.height - h * s) / 2)
    }

    func point(_ p: CGPoint) -> CGPoint {
        switch stage {
        case .court(let vp):
            CGPoint(x: offset.x + (p.y - vp.minY) * scale, y: offset.y + (p.x - vp.minX) * scale)
        case .side(let vp, _, _, _), .footwork(let vp, _):
            CGPoint(x: offset.x + (p.x - vp.minX) * scale, y: offset.y + (vp.maxY - p.y) * scale)
        }
    }

    func ballPoint(ground: CGPoint, height: Double) -> CGPoint {
        switch stage {
        case .court:
            let g = point(ground)
            return CGPoint(x: g.x, y: g.y - height * scale * 0.45)
        case .side, .footwork:
            return point(CGPoint(x: ground.x, y: height))
        }
    }

    func shadowPoint(ground: CGPoint) -> CGPoint {
        switch stage {
        case .court: point(ground)
        case .side, .footwork: point(CGPoint(x: ground.x, y: 0))
        }
    }

    func rect(_ r: CGRect) -> CGRect {
        let a = point(CGPoint(x: r.minX, y: r.minY))
        let b = point(CGPoint(x: r.maxX, y: r.maxY))
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    func length(_ feet: Double) -> Double { feet * scale }

    /// Converts a stage-space angle (degrees, CCW from +x) into a screen rotation.
    func screenAngle(_ degrees: Double) -> Angle {
        switch stage {
        case .court: .degrees(90 - degrees)
        case .side, .footwork: .degrees(-degrees)
        }
    }
}

struct DiagramRenderer {
    let diagram: Diagram
    let time: Double

    func draw(in ctx: inout GraphicsContext, size: CGSize) {
        let map = StageMapper(stage: diagram.stage, size: size)
        ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(DiagramPalette.background))
        drawStage(&ctx, map)
        for element in diagram.elements { drawElement(element, &ctx, map) }
    }

    // MARK: Stage

    private func drawStage(_ ctx: inout GraphicsContext, _ map: StageMapper) {
        switch diagram.stage {
        case .court:
            drawCourt(&ctx, map)
        case .side(let vp, let netX, let kitchens, let baselines):
            drawSide(&ctx, map, viewport: vp, netX: netX, kitchens: kitchens, baselines: baselines)
        case .footwork(let vp, let netLabelY):
            drawFootworkGround(&ctx, map, viewport: vp, netLabelY: netLabelY)
        }
    }

    private func drawCourt(_ ctx: inout GraphicsContext, _ map: StageMapper) {
        ctx.fill(Path(CGRect(origin: .zero, size: map.size)), with: .color(DiagramPalette.surround))
        ctx.fill(Path(map.rect(CGRect(x: 0, y: 0, width: 20, height: 44))), with: .color(DiagramPalette.court))
        ctx.fill(Path(map.rect(CGRect(x: 0, y: 15, width: 20, height: 14))), with: .color(DiagramPalette.kitchen))
        let lineWidth = max(1, map.length(0.17))
        var lines = Path()
        lines.addRect(map.rect(CGRect(x: 0, y: 0, width: 20, height: 44)))
        for y in [15.0, 29.0] {
            lines.move(to: map.point(pt(0, y)))
            lines.addLine(to: map.point(pt(20, y)))
        }
        lines.move(to: map.point(pt(10, 0)))
        lines.addLine(to: map.point(pt(10, 15)))
        lines.move(to: map.point(pt(10, 29)))
        lines.addLine(to: map.point(pt(10, 44)))
        ctx.stroke(lines, with: .color(DiagramPalette.line), lineWidth: lineWidth)

        var net = Path()
        net.move(to: map.point(pt(-1, 22)))
        net.addLine(to: map.point(pt(21, 22)))
        ctx.stroke(net, with: .color(DiagramPalette.net), style: StrokeStyle(lineWidth: max(2, map.length(0.35)), lineCap: .round))
        for x in [-1.0, 21.0] {
            let c = map.point(pt(x, 22))
            let r = max(2.5, map.length(0.45))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(.black.opacity(0.85)))
        }
    }

    private func drawSide(_ ctx: inout GraphicsContext, _ map: StageMapper, viewport: CGRect,
                          netX: Double?, kitchens: [ClosedRange<Double>], baselines: [Double]) {
        let groundTop = map.point(pt(viewport.minX, 0)).y
        ctx.fill(Path(CGRect(x: 0, y: groundTop, width: map.size.width, height: map.size.height - groundTop)),
                 with: .color(DiagramPalette.ground))
        let courtStart = baselines.min() ?? viewport.minX
        let courtEnd = baselines.max() ?? viewport.maxX
        let courtStrip = CGRect(x: map.point(pt(courtStart, 0)).x, y: groundTop,
                                width: map.length(courtEnd - courtStart), height: max(4, map.length(0.35)))
        ctx.fill(Path(courtStrip), with: .color(DiagramPalette.court))
        for span in kitchens {
            let r = CGRect(x: map.point(pt(span.lowerBound, 0)).x, y: groundTop,
                           width: map.length(span.upperBound - span.lowerBound), height: max(4, map.length(0.35)))
            ctx.fill(Path(r), with: .color(DiagramPalette.kitchen))
            for x in [span.lowerBound, span.upperBound] where x != netX {
                tick(&ctx, map, x: x, groundTop: groundTop)
            }
        }
        for x in baselines { tick(&ctx, map, x: x, groundTop: groundTop) }
        if let netX {
            var net = Path()
            net.move(to: map.point(pt(netX, 0)))
            net.addLine(to: map.point(pt(netX, 2.9)))
            ctx.stroke(net, with: .color(DiagramPalette.net), style: StrokeStyle(lineWidth: max(2, map.length(0.18)), lineCap: .round))
            let mesh = CGRect(x: map.point(pt(netX, 0)).x - map.length(0.12), y: map.point(pt(netX, 2.9)).y,
                              width: map.length(0.24), height: map.length(2.9))
            ctx.fill(Path(mesh), with: .color(DiagramPalette.net.opacity(0.35)))
        }
    }

    private func tick(_ ctx: inout GraphicsContext, _ map: StageMapper, x: Double, groundTop: Double) {
        let px = map.point(pt(x, 0)).x
        let r = CGRect(x: px - 1, y: groundTop, width: 2, height: max(5, map.length(0.45)))
        ctx.fill(Path(r), with: .color(DiagramPalette.line))
    }

    private func drawFootworkGround(_ ctx: inout GraphicsContext, _ map: StageMapper, viewport: CGRect, netLabelY: Double?) {
        ctx.fill(Path(CGRect(origin: .zero, size: map.size)), with: .color(DiagramPalette.court))
        guard let netLabelY else { return }
        var net = Path()
        net.move(to: map.point(pt(viewport.minX, netLabelY)))
        net.addLine(to: map.point(pt(viewport.maxX, netLabelY)))
        ctx.stroke(net, with: .color(DiagramPalette.net.opacity(0.7)), style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
        drawText("NET", at: map.point(pt(viewport.minX + 0.9, netLabelY - 0.35)), tone: .neutral, &ctx, small: true)
    }

    // MARK: Elements

    private func visible(_ window: TimeWindow?) -> Bool { window?.contains(time) ?? true }

    private func drawElement(_ element: DiagramElement, _ ctx: inout GraphicsContext, _ map: StageMapper) {
        switch element {
        case .zone(let z) where visible(z.window): drawZone(z, &ctx, map)
        case .arrow(let a) where visible(a.window): drawArrow(a, &ctx, map)
        case .link(let l): drawLink(l, &ctx, map)
        case .player(let p) where visible(p.window): drawPlayer(p, &ctx, map)
        case .foot(let f): drawFoot(f, &ctx, map)
        case .hips(let h): drawHips(h, &ctx, map)
        case .figure(let f): drawFigure(f, &ctx, map)
        case .ball(let b): drawBall(b, &ctx, map)
        case .label(let l) where visible(l.window): drawText(l.text, at: map.point(l.at), tone: l.tone, &ctx, small: false)
        default: break
        }
    }

    private func drawZone(_ zone: ZoneMark, _ ctx: inout GraphicsContext, _ map: StageMapper) {
        let r = map.rect(zone.rect)
        let pulse = 0.28 + 0.12 * sin(time * 5)
        let color = DiagramPalette.tone(zone.tone)
        ctx.fill(Path(r), with: .color(color.opacity(pulse)))
        ctx.stroke(Path(r), with: .color(color), style: StrokeStyle(lineWidth: 2, dash: [5, 3]))
        if let label = zone.label {
            drawText(label, at: CGPoint(x: r.midX, y: r.midY), tone: zone.tone, &ctx, small: true)
        }
    }

    private func drawArrow(_ arrow: ArrowMark, _ ctx: inout GraphicsContext, _ map: StageMapper) {
        let progress: Double = {
            guard let w = arrow.window else { return 1 }
            return min(1, max(0, (time - w.start) / 0.5))
        }()
        let a = map.point(arrow.from)
        let b = CGPoint.interpolate(a, map.point(arrow.to), progress)
        let color = DiagramPalette.tone(arrow.tone)
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        ctx.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, dash: arrow.dashed ? [6, 4] : []))
        guard arrow.showsHead, progress > 0.05 else { return }
        let angle = atan2(b.y - a.y, b.x - a.x)
        let headLength = 9.0
        var head = Path()
        head.move(to: b)
        head.addLine(to: CGPoint(x: b.x - headLength * cos(angle - .pi / 7), y: b.y - headLength * sin(angle - .pi / 7)))
        head.move(to: b)
        head.addLine(to: CGPoint(x: b.x - headLength * cos(angle + .pi / 7), y: b.y - headLength * sin(angle + .pi / 7)))
        ctx.stroke(head, with: .color(color), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
    }

    private func drawLink(_ link: LinkMark, _ ctx: inout GraphicsContext, _ map: StageMapper) {
        let a = map.point(link.a.value(at: time))
        let b = map.point(link.b.value(at: time))
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        ctx.stroke(path, with: .color(DiagramPalette.highlight.opacity(0.8)), style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
        if let label = link.label {
            drawText(label, at: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 - 12), tone: .highlight, &ctx, small: true)
        }
    }

    private func drawPlayer(_ player: PlayerMark, _ ctx: inout GraphicsContext, _ map: StageMapper) {
        let c = map.point(player.position.value(at: time))
        let r = max(8, map.length(1.1))
        let circle = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        ctx.fill(circle, with: .color(DiagramPalette.team(player.team)))
        ctx.stroke(circle, with: .color(.white), lineWidth: 1.5)
        ctx.draw(Text(player.label).font(.system(size: max(8, r * 0.85), weight: .bold)).foregroundStyle(.black), at: c)
    }

    private func drawFoot(_ foot: FootMark, _ ctx: inout GraphicsContext, _ map: StageMapper) {
        let lift = foot.lift.value(at: time)
        let ground = map.point(foot.position.value(at: time))
        let w = map.length(0.42)
        let h = map.length(1.0)
        let shape = Path(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerRadius: w / 2)
        if lift > 0.05 {
            var shadow = ctx
            shadow.translateBy(x: ground.x, y: ground.y)
            shadow.rotate(by: .degrees(foot.angle.value(at: time)))
            shadow.fill(shape, with: .color(.black.opacity(0.25 * lift)))
        }
        var f = ctx
        f.translateBy(x: ground.x, y: ground.y - lift * map.length(0.35))
        f.rotate(by: .degrees(foot.angle.value(at: time)))
        let color = foot.side == .left ? DiagramPalette.us : DiagramPalette.highlight
        f.fill(shape, with: .color(color.opacity(1 - 0.35 * lift)))
        f.stroke(shape, with: .color(.white), lineWidth: 1.5)
        f.draw(Text(foot.side == .left ? "L" : "R").font(.system(size: max(9, w * 0.6), weight: .heavy)).foregroundStyle(.black),
               at: CGPoint(x: 0, y: h * 0.12))
    }

    private func drawHips(_ hips: HipsMark, _ ctx: inout GraphicsContext, _ map: StageMapper) {
        let center = CGPoint.interpolate(hips.left.value(at: time), hips.right.value(at: time), 0.5)
        let c = map.point(center)
        var h = ctx
        h.translateBy(x: c.x, y: c.y)
        h.rotate(by: .degrees(hips.angle.value(at: time)))
        let w = map.length(2.3)
        let d = map.length(0.75)
        let body = Path(roundedRect: CGRect(x: -w / 2, y: -d / 2, width: w, height: d), cornerRadius: d / 2)
        h.fill(body, with: .color(.white.opacity(0.18)))
        h.stroke(body, with: .color(.white.opacity(0.8)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
        var nose = Path()
        nose.move(to: CGPoint(x: -d * 0.4, y: -d / 2))
        nose.addLine(to: CGPoint(x: 0, y: -d * 1.1))
        nose.addLine(to: CGPoint(x: d * 0.4, y: -d / 2))
        h.stroke(nose, with: .color(.white.opacity(0.8)), lineWidth: 1.5)
    }

    private func drawFigure(_ figure: FigureMark, _ ctx: inout GraphicsContext, _ map: StageMapper) {
        let pose = figure.pose.value(at: time)
        let root = figure.root.value(at: time)
        let dir = figure.facesRight ? 1.0 : -1.0
        func world(_ p: CGPoint) -> CGPoint { map.point(CGPoint(x: root.x + dir * p.x, y: root.y + p.y)) }
        let limb = max(2.5, map.length(0.26))
        let back = StrokeStyle(lineWidth: limb, lineCap: .round, lineJoin: .round)

        func stroke(_ points: [CGPoint], _ color: Color) {
            var path = Path()
            path.addLines(points.map(world))
            ctx.stroke(path, with: .color(color), style: back)
        }

        stroke([pose.hip, pose.kneeBack, pose.footBack], DiagramPalette.figureBack)
        stroke([pose.neck, pose.elbowFree, pose.handFree], DiagramPalette.figureBack)
        stroke([pose.neck, pose.hip], DiagramPalette.figure)
        stroke([pose.hip, pose.kneeFront, pose.footFront], DiagramPalette.figure)

        let headCenter = world(pose.head)
        let headRadius = max(4, map.length(0.42))
        ctx.fill(Path(ellipseIn: CGRect(x: headCenter.x - headRadius, y: headCenter.y - headRadius,
                                        width: 2 * headRadius, height: 2 * headRadius)),
                 with: .color(DiagramPalette.figure))

        stroke([pose.neck, pose.elbowPaddle, pose.handPaddle], DiagramPalette.figure)

        let hand = world(pose.handPaddle)
        let stageAngle = figure.facesRight ? pose.paddleAngle : 180 - pose.paddleAngle
        var paddle = ctx
        paddle.translateBy(x: hand.x, y: hand.y)
        paddle.rotate(by: map.screenAngle(stageAngle))
        let handle = map.length(0.45)
        let faceLength = map.length(0.85)
        let faceWidth = map.length(0.7)
        paddle.fill(Path(roundedRect: CGRect(x: 0, y: -limb * 0.35, width: handle, height: limb * 0.7), cornerRadius: 1),
                    with: .color(.black.opacity(0.8)))
        let face = Path(roundedRect: CGRect(x: handle, y: -faceWidth / 2, width: faceLength, height: faceWidth),
                        cornerRadius: faceWidth * 0.35)
        paddle.fill(face, with: .color(DiagramPalette.team(figure.team)))
        paddle.stroke(face, with: .color(.black.opacity(0.6)), lineWidth: 1)
    }

    private func drawBall(_ ball: BallPath, _ ctx: inout GraphicsContext, _ map: StageMapper) {
        for flight in ball.flights where flight.marksBounce && time >= flight.end {
            let p = map.shadowPoint(ground: flight.to)
            let s = 5.0
            var x = Path()
            x.move(to: CGPoint(x: p.x - s, y: p.y - s))
            x.addLine(to: CGPoint(x: p.x + s, y: p.y + s))
            x.move(to: CGPoint(x: p.x + s, y: p.y - s))
            x.addLine(to: CGPoint(x: p.x - s, y: p.y + s))
            ctx.stroke(x, with: .color(DiagramPalette.highlight), lineWidth: 2)
            if let label = flight.bounceLabel {
                let dy: Double = if case .court = diagram.stage { 14 } else { -18 }
                drawText(label, at: CGPoint(x: p.x, y: p.y + dy), tone: .highlight, &ctx, small: true)
            }
        }

        guard case let .visible(ground, height, active) = ball.position(at: time) else { return }

        if let active {
            var trail = Path()
            let samples = 24
            for i in 0...samples {
                let s = active.state(atProgress: Double(i) / Double(samples))
                let p = map.ballPoint(ground: s.ground, height: s.height)
                if i == 0 { trail.move(to: p) } else { trail.addLine(to: p) }
            }
            ctx.stroke(trail, with: .color(DiagramPalette.ball.opacity(0.35)), style: StrokeStyle(lineWidth: 1.5, dash: [3, 4]))
        }

        let shadow = map.shadowPoint(ground: ground)
        let sr = max(3, map.length(0.35))
        ctx.fill(Path(ellipseIn: CGRect(x: shadow.x - sr, y: shadow.y - sr * 0.45, width: 2 * sr, height: sr * 0.9)),
                 with: .color(.black.opacity(0.35)))
        let c = map.ballPoint(ground: ground, height: height)
        let r = max(4, map.length(0.38))
        let body = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        ctx.fill(body, with: .color(DiagramPalette.ball))
        ctx.stroke(body, with: .color(.black.opacity(0.5)), lineWidth: 1)
    }

    private func drawText(_ text: String, at point: CGPoint, tone: Tone, _ ctx: inout GraphicsContext, small: Bool) {
        let resolved = ctx.resolve(
            Text(text)
                .font(.system(size: small ? 10 : 12, weight: .semibold))
                .foregroundStyle(tone == .neutral ? Color.white : DiagramPalette.tone(tone))
        )
        let size = resolved.measure(in: CGSize(width: 240, height: 60))
        let box = CGRect(x: point.x - size.width / 2 - 5, y: point.y - size.height / 2 - 2,
                         width: size.width + 10, height: size.height + 4)
        ctx.fill(Path(roundedRect: box, cornerRadius: 5), with: .color(.black.opacity(0.6)))
        ctx.draw(resolved, at: point, anchor: .center)
    }
}
