import AVFoundation

/// What it sounds like. Every sound is made by tools/sound/make.py.
@MainActor
final class Noise {
    /// Turned off in the app. It's quiet too when the phone's switched to silent, and it doesn't stop anybody's music.
    static var isQuiet: Bool {
        get { UserDefaults.standard.bool(forKey: "isQuiet") }
        set { UserDefaults.standard.set(newValue, forKey: "isQuiet") }
    }

    private var players: [String: AVAudioPlayer] = [:]
    private var turn: [String: Int] = [:]
    /// The tune he whistles, over and over: which of the five notes.
    private let tune = [0, 2, 3, 2, 4, 3, 2, 1]

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default)
        try? session.setActive(true)
        for (name, count) in Self.takes {
            for take in 0..<count {
                let file = count == 1 ? name : "\(name)-\(take)"
                guard let url = Bundle.main.url(forResource: file, withExtension: "wav"), let player = try? AVAudioPlayer(contentsOf: url) else {
                    assertionFailure("\(file).wav isn't in the app")
                    continue
                }
                player.prepareToPlay()
                players[file] = player
            }
        }
    }

    /// How many there are of each. Things that happen often have more than one.
    private static let takes = [
        "tap": 1, "done": 1, "paid": 1, "paid-all": 1, "fall": 1, "caught": 1, "let-go": 1, "shake": 3, "out": 1,
        "ticket": 1, "pizza": 1, "taxi": 1, "coin": 4, "crash": 1, "up": 1, "brush": 2, "hop": 2, "whistle": 5,
    ]

    func play(_ beat: Stage.Beat) {
        guard !Self.isQuiet else { return }
        switch beat {
        case .tap, .lend: play("tap")
        case .done: play("done")
        case .fall: play("fall")
        case .caught: play("caught")
        case .grab: play("shake", volume: 0.6)
        case .tick: play("shake")
        case .out: play("out")
        case .land(let item):
            play(["ticket", "pizza", "taxi"][item.rawValue])
            play(item == .taxi ? "paid-all" : "paid")
        case .coin: play("coin", volume: 0.7)
        case .letGo: play("let-go")
        case .crash: play("crash")
        case .up: play("up")
        case .brush: play("brush")
        case .hop: play("hop")
        case .whistle(let note): play("whistle-\(tune[note % tune.count])", volume: 0.55)
        }
    }

    private func play(_ name: String, volume: Float = 1) {
        let count = Self.takes[name] ?? 1
        let file = count == 1 ? name : "\(name)-\(turn[name, default: 0] % count)"
        turn[name, default: 0] += 1
        guard let player = players[file] else { return }
        player.volume = volume
        player.currentTime = 0
        player.play()
    }
}
