import AVFoundation
import UIKit

final class SoundManager {
    static let shared = SoundManager ()

    private var players: [String: AVAudioPlayer] = [:]
    private let light = UIImpactFeedbackGenerator (style: .light)
    private let notice = UINotificationFeedbackGenerator ()

    private init () {
        // Ambient: obey the silent switch and never stop the player's own music.
        try? AVAudioSession.sharedInstance ().setCategory (.ambient, options: .mixWithOthers)
        for (name, ext) in [("correct", "wav"), ("wrong", "wav"), ("game_over", "wav"), ("complete", "mp3")] {
            guard let url = Bundle.main.url (forResource: name, withExtension: ext),
                  let player = try? AVAudioPlayer (contentsOf: url) else {
                assertionFailure ("SoundManager: could not load \(name).\(ext)")
                continue
            }
            player.prepareToPlay ()
            players[name] = player
        }
    }

    func playCorrect () {
        play ("correct")
        if AppSettings.isOn (AppSettings.haptics) { light.impactOccurred () }
    }

    func playWrong () {
        play ("wrong")
        if AppSettings.isOn (AppSettings.haptics) { notice.notificationOccurred (.error) }
    }

    func playGameOver () { play ("game_over") }

    func playComplete () {
        play ("complete")
        if AppSettings.isOn (AppSettings.haptics) { notice.notificationOccurred (.success) }
    }

    private func play (_ name: String) {
        guard AppSettings.isOn (AppSettings.sound), let player = players[name] else { return }
        player.currentTime = 0
        player.play ()
    }
}
