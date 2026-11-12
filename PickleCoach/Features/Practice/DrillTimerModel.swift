import Foundation
import Observation
import UIKit

@Observable
final class DrillTimerModel {
    enum State: Equatable {
        case idle
        case running
        case paused
        case finished
    }

    enum Phase: Equatable {
        case work(round: Int)
        case rest(afterRound: Int)
    }

    let timer: DrillTimer
    private(set) var state: State = .idle
    private(set) var phase: Phase = .work(round: 1)
    private(set) var remaining: TimeInterval
    private(set) var phaseChangeCount = 0

    private var phaseEnd: Date?
    private var ticker: Task<Void, Never>?

    init(timer: DrillTimer) {
        self.timer = timer
        remaining = TimeInterval(timer.workSeconds)
    }

    var isResting: Bool {
        if case .rest = phase { return true }
        return false
    }

    var phaseTitle: String {
        switch state {
        case .idle: return "Ready: \(timer.rounds) round\(timer.rounds == 1 ? "" : "s")"
        case .finished: return "Done! Nice work."
        case .running, .paused:
            switch phase {
            case .work(let round): return "Round \(round) of \(timer.rounds)"
            case .rest: return "Rest"
            }
        }
    }

    func start() {
        phase = .work(round: 1)
        remaining = TimeInterval(timer.workSeconds)
        run()
    }

    func pause() {
        guard state == .running else { return }
        updateRemaining(now: .now)
        stopTicker()
        state = .paused
    }

    func resume() {
        guard state == .paused else { return }
        run()
    }

    func reset() {
        stopTicker()
        state = .idle
        phase = .work(round: 1)
        remaining = TimeInterval(timer.workSeconds)
    }

    func skipPhase() {
        advance()
    }

    private func run() {
        state = .running
        phaseEnd = Date.now.addingTimeInterval(remaining)
        UIApplication.shared.isIdleTimerDisabled = true
        ticker?.cancel()
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(200))
                guard let self, !Task.isCancelled else { return }
                self.tick()
            }
        }
    }

    private func tick() {
        updateRemaining(now: .now)
        if remaining <= 0 { advance() }
    }

    private func updateRemaining(now: Date) {
        guard let phaseEnd else { return }
        remaining = max(0, phaseEnd.timeIntervalSince(now))
    }

    private func advance() {
        phaseChangeCount += 1
        switch phase {
        case .work(let round) where round >= timer.rounds:
            stopTicker()
            state = .finished
            remaining = 0
            return
        case .work(let round):
            if timer.restSeconds > 0 {
                phase = .rest(afterRound: round)
                remaining = TimeInterval(timer.restSeconds)
            } else {
                phase = .work(round: round + 1)
                remaining = TimeInterval(timer.workSeconds)
            }
        case .rest(let round):
            phase = .work(round: round + 1)
            remaining = TimeInterval(timer.workSeconds)
        }
        if state == .running {
            phaseEnd = Date.now.addingTimeInterval(remaining)
        }
    }

    private func stopTicker() {
        ticker?.cancel()
        ticker = nil
        phaseEnd = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }
}
