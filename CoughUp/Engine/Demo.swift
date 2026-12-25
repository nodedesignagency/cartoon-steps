import Foundation

/// The recording's script: once, for the app and for the preview.
enum Demo {
    static let length = 21.0

    private enum Act { case open, grab, release, go, lend }
    private static let script: [(time: Double, act: Act)] = [(1.7, .open), (5.0, .grab), (14.3, .release), (16.1, .go), (18.9, .lend)]
    private static let shakes: [(start: Double, item: Item)] = [(5.25, .ticket), (8.2, .pizza), (11.3, .taxi)]

    /// Plays on from where the stage is.
    static func play(_ stage: inout Stage, to end: Double) {
        while stage.time + Stage.step <= end + 1e-9 {
            let now = stage.time, then = now + Stage.step
            for cue in script where cue.time >= now && cue.time < then {
                switch cue.act {
                case .open: stage.open()
                case .grab: stage.grab()
                case .release: stage.release()
                case .go: stage.leave()
                case .lend: stage.lend()
                }
            }
            if stage.isHeld { stage.drag(drag(at: then)) }
            stage.advance(to: then)
        }
    }

    private static func drag(at time: Double) -> Vec {
        for shake in shakes where time >= shake.start {
            if let far = Stage.path(for: shake.item, at: time - shake.start) { return far }
        }
        return Vec(0, 0)
    }

    struct Touch: Equatable, Codable { var place: Vec, press: Double, opacity: Double }

    /// Where the finger is.
    static func touch(at time: Double, fist: Vec) -> Touch? {
        func tap(_ x: Double, _ y: Double, at moment: Double) -> Touch? {
            let from = time - moment + 0.42, to = moment + 0.3 - time
            guard from > 0, to > 0 else { return nil }
            return Touch(place: Vec(x, y), press: smooth((time - moment + 0.1) / 0.1) * (1 - smooth((time - moment - 0.06) / 0.12)), opacity: min(smooth(from / 0.2), smooth(to / 0.18)))
        }
        if let touch = tap(210, 271, at: 1.7) ?? tap(196.5, 797, at: 16.1) ?? tap(196.5, 764, at: 18.9) { return touch }
        guard time > 4.6, time < 14.6 else { return nil }
        return Touch(place: fist + Vec(6, 26), press: smooth((time - 4.92) / 0.1) * (1 - smooth((time - 14.24) / 0.1)), opacity: min(smooth((time - 4.6) / 0.25), 1 - smooth((time - 14.32) / 0.22)))
    }
}
