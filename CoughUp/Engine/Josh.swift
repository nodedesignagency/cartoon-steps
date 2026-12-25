import Foundation

/// How Josh moves. The fist goes where it's told, and every limb follows the one above it: late, and too far.
///
/// It's a line of springs, each with a limit, so he always comes to rest. Two others were tried first. Joints that
/// throw the next one gained energy and flailed for ever, and loose rope made him a rag.
struct Josh {
    /// What has hold of the fist.
    enum Hold: Equatable {
        /// Up out of sight.
        case away
        /// On the way down, and then caught by the arm.
        case falling, caught
        /// Hanging there, or in your hand.
        case free, finger(Vec)
        /// Pulled back up.
        case rising
    }

    private static let ways: [Limb: Way] = [
        .shin: Way(10, 0.32, follow: 0, across: 0.0040, down: 0, limit: 0.6),
        .thigh: Way(23, 0.48, follow: 0.95, across: 0.0011, down: 0, limit: 0.6),
        .hips: Way(23, 0.48, follow: 0.95, across: 0.0004, down: 0, limit: 0.6),
        .belly: Way(19, 0.46, follow: 0.95, across: 0, down: 0, limit: 0.62),
        .chest: Way(19, 0.44, follow: 0.95, across: 0, down: 0, limit: 0.66),
        .head: Way(14, 0.34, follow: 0.95, across: 0, down: 0.0004, limit: 0.8),
        .hair: Way(11.5, 0.24, follow: 1, across: 0, down: 0.0009, limit: 1.15),
        .thigh2: Way(15, 0.24, follow: 1, across: 0.0006, down: 0.0016, limit: 0.5),
        .shin2: Way(13, 0.20, follow: 1, across: 0, down: -0.0016, limit: 0.7),
        .foot: Way(17, 0.18, follow: 1, across: 0, down: 0.0012, limit: 0.7),
        .upperL: Way(13, 0.27, follow: 0.95, across: 0, down: 0.0007, limit: 0.85),
        .foreL: Way(13.5, 0.23, follow: 1, across: 0, down: -0.0006, limit: 1.05),
        .handL: Way(14, 0.20, follow: 1, across: 0, down: 0.0009, limit: 1.2),
    ]

    /// How far up he has to be to be out of sight.
    static let height = 780.0

    private(set) var joints = bones.map { Joint(root: $0.from) }
    /// How far the fist is from where it was drawn.
    private(set) var pull = Vec(0, -Josh.height)
    private(set) var speed = Vec(0, 0)
    /// What he's just been put through, smoothed.
    private(set) var jolt = Vec(0, 0)

    private var before = Vec(0, 0)
    /// All of him swinging from the fist, slower than any part of him.
    private var swing = 0.0, swingSpeed = 0.0
    private var wrist = bones[Limb.handR.rawValue].from, wristSpeed = Vec(0, 0), pocketBefore: Vec?
    private var isGripping = true
    /// Once he's let go: where his ankle is, and how fast he's falling.
    private var dropped: (ankle: Vec, speed: Double)?, isDown = false

    subscript(limb: Limb) -> Joint { joints[limb.rawValue] }

    var fist: Vec { bones[Limb.fist.rawValue].from + pull }
    var isDropped: Bool { dropped != nil }

    /// The hand opens. It keeps the shoe.
    mutating func drop() {
        guard dropped == nil else { return }
        dropped = (self[.shin].root, max(0, speed.y))
    }

    /// His head's on the ground.
    mutating func stop() { isDown = true }

    /// His own joints once he's fallen out of the hand: his foot goes with his shin, not with the fist.
    var fallen: [Joint] {
        joined([.arm, .fist], to: .shin)
    }

    /// The hand, once he's fallen out of it: nothing of it goes with him.
    var hand: [Joint] {
        joined(Limb.allCases.filter { $0 != .arm && $0 != .fist }, to: .fist)
    }

    /// All his joints, with some of them going wherever another one goes.
    private func joined(_ limbs: [Limb], to other: Limb) -> [Joint] {
        var all = joints
        let joint = self[other], from = bones[other.rawValue].from
        for limb in limbs {
            all[limb.rawValue] = Joint(root: joint.root + (bones[limb.rawValue].from - from).turned(by: joint.turn))
            all[limb.rawValue].turn = joint.turn
        }
        return all
    }

    var crown: Vec { place(bones[Limb.head.rawValue].to, on: .head) }

    /// Where a point he was drawn with is now, if it goes with `limb`.
    func place(_ point: Vec, on limb: Limb) -> Vec {
        let bone = bones[limb.rawValue], joint = joints[limb.rawValue], from = point - bone.from
        let along = (from * bone.along).sum() * (joint.stretch - 1)
        return joint.root + (from + bone.along * along).turned(by: joint.turn)
    }

    /// Puts him where he hangs, with nothing moving.
    mutating func hang() {
        self = Josh()
        pull = Vec(0, 0)
    }

    /// `loose` is how much the hand has slipped off his pocket, from 0 to 1.
    mutating func step(_ dt: Double, time: Double, hold: Hold, loose: Double, sway: Double) {
        move(dt, hold)
        let felt: Vec = (speed - before) / dt
        jolt += (felt - jolt) * 0.3
        before = speed
        // Being caught is a far bigger jolt than any shake.
        var hit = Vec(clamp(jolt.x, -16000, 16000), clamp(jolt.y, -15000, 15000))
        reach(dt)
        if let fall = dropped {
            // Nothing's holding him, so nothing the hand does gets to him.
            hit = Vec(0, 0)
            if !isDown {
                let speed = fall.speed + 4200 * dt
                dropped = (fall.ankle + Vec(0, speed * dt), speed)
            }
        }

        swingSpeed += (0.0009 * hit.x - 22.09 * swing - 1.41 * swingSpeed) * dt
        swing += swingSpeed * dt

        for index in 2..<bones.count {
            let bone = bones[index], above = bone.parent!
            joints[index].root = index == 2 ? dropped?.ankle ?? place(bone.from, on: above) : place(bone.from, on: above)
            guard let way = Self.ways[bone.limb] else { continue }
            let breath = 0.017 * sin(time * 2.05 - Double(index) * 0.33) * sway * (index == 2 ? 1 : 0.35)
            let wanted = (index == 2 ? swing : way.follow * joints[above.rawValue].turn) + breath
            var joint = joints[index]
            way.pull(&joint, to: wanted, jolt: hit, dt)
            // He's rubber: a jolt along him stretches him.
            let pulled: Double = 520 * (1 - joint.stretch) - 12 * joint.give - 0.0021 * hit.y
            joint.give += pulled * dt
            joint.stretch = clamp(joint.stretch + joint.give * dt, 0.92, 1.11)
            joints[index] = joint
        }
        grip(dt, loose: loose)
    }

    mutating func push(_ more: Vec) { speed += more }

    /// The hand comes off the pocket.
    mutating func slip() {
        isGripping = false
        wristSpeed = wristSpeed * Vec(0.6, 0.4) + Vec(420, -520)
    }

    // MARK: The fist, and the arm it's on

    private mutating func move(_ dt: Double, _ hold: Hold) {
        func spring(to aim: Vec, _ stiff: Double, _ drag: Double) {
            let draw: Vec = (aim - pull) * stiff, brake: Vec = speed * drag
            speed += (draw - brake) * dt
        }
        switch hold {
        case .away:
            pull = Vec(0, -Self.height)
            speed = Vec(0, 0)
            before = Vec(0, 0)
            return
        case .falling: speed.y += 4200 * dt
        case .caught: spring(to: Vec(0, 0), 1500, 26)
        case .free: spring(to: Vec(0, 0), 260, 15)
        case .finger(let aim): spring(to: aim, 1500, 62)
        case .rising:
            let across: Double = -pull.x * 200 - speed.x * 24
            speed += Vec(across, -9000) * dt
        }
        pull += speed * dt
    }

    private mutating func reach(_ dt: Double) {
        let arm = bones[Limb.arm.rawValue], drawn = bones[Limb.fist.rawValue].from, fist = fist
        // It comes out of the island, wherever along it is nearest.
        let slot = Vec(clamp(drawn.x + (fist.x - drawn.x) * 0.7, 170, 232), min(36, fist.y - 26))
        let way = fist - slot, long = way.length, whole = drawn - arm.from
        joints[0].root = slot - way / long * 88
        joints[0].turn = atan2(way.y, way.x) - atan2(whole.y, whole.x)
        joints[0].stretch = (long + 88) / whole.length

        let lean = (isDropped ? 0 : self[.shin].turn * 0.34) + joints[0].turn * 0.5
        let draw: Double = (lean - joints[1].turn) * 900
        joints[1].speed += (draw - joints[1].speed * 50) * dt
        joints[1].turn += joints[1].speed * dt
        joints[1].root = fist
    }

    // MARK: The hand on his pocket

    /// It's glued there until the taxi goes. Then it flies, and comes back to feel for it.
    private mutating func grip(_ dt: Double, loose: Double) {
        let upper = bones[Limb.upperR.rawValue], fore = bones[Limb.foreR.rawValue], hand = bones[Limb.handR.rawValue]
        let pocket = place(hand.from, on: .hips), pocketSpeed = pocketBefore.map { (pocket - $0) / dt } ?? Vec(0, 0)
        pocketBefore = pocket
        let shoulder = joints[Limb.upperR.rawValue].root
        if loose < 0.001, isGripping {
            wrist = pocket
            wristSpeed = pocketSpeed
        } else {
            // Loose, it wants to be out to the side.
            let aim = mix(pocket, shoulder + Vec(88, -10), loose)
            let stiff = mix(420, 9, loose) * (1 + loose * 3), drag = mix(34, 2.4, loose)
            let draw: Vec = (aim - wrist) * stiff
            let brake: Vec = (wristSpeed - pocketSpeed * (1 - loose)) * drag
            wristSpeed += (draw - brake) * dt
            wrist += wristSpeed * dt
            if loose < 0.001, (wrist - pocket).length < 0.4 { isGripping = true }
        }

        // The elbow goes where two lengths of arm put it, and the arm stretches if the hand's too far.
        let way = wrist - shoulder, far = way.length
        let give = max(1, far / ((upper.length + (hand.from - fore.from).length) * 0.985))
        let a = (fore.from - upper.from).length * give, b = (hand.from - fore.from).length * give
        let span = clamp(far, abs(a - b) + 1, (a + b) * 0.999)
        let corner: Double = (a * a + span * span - b * b) / (2 * a * span)
        let bend = acos(clamp(corner, -1, 1)), out = atan2(way.y, way.x) + bend
        let elbow = shoulder + Vec(cos(out), sin(out)) * a

        aim(.upperR, at: elbow, from: shoulder, drawn: fore.from - upper.from)
        aim(.foreR, at: wrist, from: elbow, drawn: hand.from - fore.from)
        var palm = joints[Limb.handR.rawValue]
        let hips = self[.hips].turn, wanted = mix(hips, near(self[.foreR].turn, hips), clamp(loose * 1.2))
        let draw: Double = (wanted - palm.turn) * mix(2600, 240, loose), brake: Double = palm.speed * mix(90, 13, loose)
        palm.speed += (draw - brake) * dt
        palm.turn += palm.speed * dt
        palm.root = wrist
        joints[Limb.handR.rawValue] = palm
    }

    private mutating func aim(_ limb: Limb, at end: Vec, from root: Vec, drawn: Vec) {
        let way = end - root
        joints[limb.rawValue].root = root
        joints[limb.rawValue].turn = near(atan2(way.y, way.x) - atan2(drawn.y, drawn.x), joints[limb.rawValue].turn)
        joints[limb.rawValue].stretch = way.length / drawn.length
    }

    /// The same angle, the way round that's closest to `other`.
    private func near(_ angle: Double, _ other: Double) -> Double {
        angle - 2 * .pi * ((angle - other) / (2 * .pi)).rounded()
    }
}
