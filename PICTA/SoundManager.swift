import AVFoundation
import AudioToolbox

class SoundManager {
    static let shared = SoundManager ()
    
    private var correctSound:  SystemSoundID = 0
    private var wrongSound:    SystemSoundID = 0
    private var gameOverSound: SystemSoundID = 0
    private var completePlayer: AVAudioPlayer?
    
    init () {
        correctSound  = loadSound (named: "correct",   ext: "wav")
        wrongSound    = loadSound (named: "wrong",     ext: "wav")
        gameOverSound = loadSound (named: "game_over", ext: "wav")
        loadComplete ()
    }
    
    private func loadSound (named name: String, ext: String) -> SystemSoundID {
        guard let url = Bundle.main.url (forResource: name, withExtension: ext) else {
            print ("SoundManager: could not find \(name).\(ext)")
            return 0
        }
        var soundID: SystemSoundID = 0
        AudioServicesCreateSystemSoundID (url as CFURL, &soundID)
        return soundID
    }
    
    private func loadComplete () {
        guard let url = Bundle.main.url (forResource: "complete", withExtension: "mp3") else {
            print ("SoundManager: could not find complete.mp3")
            return
        }
        completePlayer = try? AVAudioPlayer (contentsOf: url)
        completePlayer?.prepareToPlay ()
    }
    
    func playCorrect ()  { AudioServicesPlaySystemSound (correctSound) }
    func playWrong ()    { AudioServicesPlaySystemSound (wrongSound) }
    func playGameOver () { AudioServicesPlaySystemSound (gameOverSound) }
    func playComplete () {
        completePlayer?.currentTime = 0
        completePlayer?.play ()
    }
}
