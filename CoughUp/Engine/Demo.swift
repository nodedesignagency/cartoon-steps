import Foundation

/// The recording's script: once, for the app and for the preview.
enum Demo {
    static let length = 27.0

    private enum Act { case open, grab, release, letGo, lend }
    private static let script: [(time: Double, act: Act)] = [(3.1, .open), (6.3, .grab), (15.6, .release), (17.3, .letGo), (25.2, .lend)]
    private static let shakes: [(start: Double, item: Item)] = [(6.55, .ticket), (9.5, .pizza), (12.6, .taxi)]

    /// Plays on from where the stage is.
    static func play(_ stage: inout Stage, to end: Double) {
        while stage.time + Stage.step <= end + 1e-9 {
            let now = stage.time, then = now + Stage.step
            for cue in script where cue.time >= now && cue.time < then {
                switch cue.act {
                case .open: stage.open()
                case .grab: stage.grab()
                case .release: stage.release()
                case .letGo: stage.letGo()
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
        if let touch = tap(196.5, 797, at: 3.1) ?? tap(196.5, 797, at: 17.3) ?? tap(196.5, 797, at: 25.2) { return touch }
        guard time > 5.9, time < 15.9 else { return nil }
        return Touch(place: fist + Vec(6, 26), press: smooth((time - 6.22) / 0.1) * (1 - smooth((time - 15.54) / 0.1)), opacity: min(smooth((time - 5.9) / 0.25), 1 - smooth((time - 15.62) / 0.22)))
    }
}
