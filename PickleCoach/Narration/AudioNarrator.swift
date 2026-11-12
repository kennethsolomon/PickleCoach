import AVFoundation
import Observation

enum NarrationError: LocalizedError {
    case missingFile(String)
    case playbackFailed(file: String, underlying: Error)
    case couldNotStart(file: String)

    var errorDescription: String? {
        switch self {
        case .missingFile(let file): "Narration file '\(file)' is missing from the app bundle."
        case .playbackFailed(let file, let underlying): "Couldn't play '\(file)': \(underlying.localizedDescription)"
        case .couldNotStart(let file): "Audio playback for '\(file)' didn't start."
        }
    }
}

/// Plays one narration at a time across the app. Starting a new narration stops the previous one.
@Observable
final class AudioNarrator: NSObject, AVAudioPlayerDelegate {
    private(set) var ownerId: String?
    private(set) var isPlaying = false
    private(set) var duration: TimeInterval = 0

    @ObservationIgnored private var player: AVAudioPlayer?

    var currentTime: TimeInterval { player?.currentTime ?? 0 }

    func isActive(_ owner: String) -> Bool { ownerId == owner }

    func play(file: String, owner: String, from start: TimeInterval = 0) throws {
        stop()
        let name = (file as NSString).deletingPathExtension
        let ext = (file as NSString).pathExtension
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
            throw NarrationError.missingFile(file)
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio)
            try session.setActive(true)
            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.delegate = self
            newPlayer.currentTime = start
            guard newPlayer.play() else { throw NarrationError.couldNotStart(file: file) }
            player = newPlayer
            duration = newPlayer.duration
            ownerId = owner
            isPlaying = true
        } catch let error as NarrationError {
            throw error
        } catch {
            throw NarrationError.playbackFailed(file: file, underlying: error)
        }
    }

    func pause() {
        player?.pause()
        isPlaying = false
    }

    func resume() {
        guard let player else { return }
        isPlaying = player.play()
    }

    func seek(to time: TimeInterval) {
        player?.currentTime = max(0, min(time, duration))
    }

    func stop() {
        player?.stop()
        player = nil
        ownerId = nil
        isPlaying = false
        duration = 0
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let finished = ObjectIdentifier(player)
        Task { @MainActor in
            if let current = self.player, ObjectIdentifier(current) == finished { self.stop() }
        }
    }
}
