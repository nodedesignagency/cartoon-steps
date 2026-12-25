import Foundation

/// What happens when he's let go: down on his head, a heap, up again, a brush, and off on one foot. The hand keeps his shoe.
struct Landing {
    enum Part { case dropping, heap, up, gone }

    /// Dust: a scribbled cloud that swells and goes.
    struct Puff { let place: Vec, start: Double, size: Double, drift: Vec }

    static let ground = 757.0
    /// How long he lies there, stands there, and how he hops.
    private static let lies = 1.25, stands = 2.3, hop = (time: 0.33, far: 84.0, high: 36.0), hops = 4

    private(set) var part = Part.dropping
    private(set) var puffs: [Puff] = []
    private(set) var heap = Rag.heap, walker = Rag.upright
    /// When the part he's in began.
    private(set) var since: Double
    /// How tall he is against how he was drawn. He gets wider as he gets shorter.
    private(set) var tall = 1.0
    private var spring = 0.0, dice = Dice(21), hopped = 0, brushed = 0, hasTwitched = false, isUp = false
    private let feet = Stick.upright[0].from
    private var place = Stick.upright[0].from

    init(at time: Double) { since = time }

    var size: Vec { Vec(pow(max(0.2, tall), -0.55), tall) }
    /// What he's squashed towards.
    var pivot: Vec { part == .up ? Vec(place.x, 752) : Vec(196, Self.ground) }
    /// How long he's been in this part of it.
    func age(at time: Double) -> Double { time - since }
    var isLeaving: Bool { hopped > 1 }
    func isBlinking(at time: Double) -> Bool {
        let age = time - since
        return part == .up && (age > 0.62 && age < 0.74 || age > 1.96 && age < 2.08)
    }

    /// His head's on the ground: the rest of him keeps coming. True when there's nothing left of him but a heap.
    mutating func crumple(_ dt: Double) -> Bool {
        tall = max(0.34, tall - 9.5 * dt)
        return tall <= 0.35
    }

    mutating func crash(at time: Double) {
        part = .heap
        since = time
        tall = 0.72
        spring = 2
        for (limb, speed) in [("shinL", 7.0), ("footL", 13), ("shinR", -7), ("footR", -13), ("palm", -7), ("kneeL", -3), ("kneeR", 3), ("hair", 4)] { heap.kick(limb, speed) }
        puff(7, across: 20...372, y: 742, size: 21...36, out: 95, at: time)
    }

    /// Plays on. Says what there is to feel and hear.
    mutating func step(_ dt: Double, time: Double) -> [Stage.Beat] {
        var beats: [Stage.Beat] = []
        let age = time - since
        switch part {
        case .dropping, .gone: break
        case .heap:
            heap.step(dt, root: Stick.heap[0].from)
            if age > 0.75, !hasTwitched {
                hasTwitched = true
                heap.kick("footL", 9)
                heap.kick("shinL", 2.5)
            }
            // He gathers himself, and springs up.
            squash(to: age > Self.lies ? 0.72 : 1, dt, pace: age > Self.lies ? 22 : 25, drag: 0.24)
            if age > Self.lies + 0.13 {
                part = .up
                since = time
                tall = 0.6
                spring = 9
                puff(5, across: 90...330, y: 742, size: 16...28, out: 70, at: time)
                beats.append(.up)
            }
        case .up:
            step(up: dt, age: age, time: time, &beats)
        }
        return beats
    }

    private mutating func step(up dt: Double, age: Double, time: Double, _ beats: inout [Stage.Beat]) {
        var poses: [String: Double] = [:], high = 0.0, across = 0.0
        // Out of the heap, in one jump.
        if age < 0.34 {
            across = -34 * (1 - age / 0.34)
            high = 60 * 4 * (age / 0.34) * (1 - age / 0.34)
        } else if !isUp {
            isUp = true
            tall = 0.93
            beats.append(.hop)
        }
        // Three strokes down the front of his jumper.
        let brush = (age - 0.72) / 0.32
        if brush > 0, brush < 3 {
            let stroke = sin(brush * 2 * .pi)
            poses["foreR"] = 0.09 * stroke
            poses["handR"] = 0.2 * stroke
            if Int(brush) >= brushed {
                brushed += 1
                beats.append(.brush)
                puffs.append(Puff(place: Vec(218 + dice.roll(-12...12), 404), start: time, size: dice.roll(8...12), drift: Vec(dice.roll(-30 ... -12), dice.roll(6...22))))
                puffs.append(Puff(place: Vec(236 + dice.roll(-10...10), 412), start: time + 0.05, size: dice.roll(6...9), drift: Vec(dice.roll(4...22), dice.roll(10...26))))
            }
        }
        // And off, on the foot that has a shoe.
        let off = age - Self.stands
        if off > 0 {
            let step = off / Self.hop.time, number = Int(step), part = step - Double(number)
            if number >= hopped {
                if hopped > 0 { puffs.append(Puff(place: place + Vec(-8, 8), start: time, size: dice.roll(10...14), drift: Vec(-26, -4))) }
                hopped = number + 1
                tall = 0.86
                spring = 2.6
                beats.append(.hop)
            }
            across = (Double(number) + part) * Self.hop.far
            high = Self.hop.high * 4 * part * (1 - part)
            poses["back"] = 0.07
        } else if off > -0.16 {
            // Down first, to jump.
            squash(to: 0.86, dt, pace: 24, drag: 0.6)
        }
        if off <= -0.16 || off > 0 { squash(to: 1, dt, pace: 24, drag: 0.3) }
        place = feet + Vec(across, -high)
        walker.step(dt, root: place, poses: poses)
        if off > Double(Self.hops) * Self.hop.time { self.part = .gone }
    }

    private mutating func squash(to wanted: Double, _ dt: Double, pace: Double, drag: Double) {
        let draw: Double = pace * pace * (wanted - tall), brake: Double = 2 * drag * pace * spring
        spring += (draw - brake) * dt
        tall += spring * dt
    }

    private mutating func puff(_ count: Int, across: ClosedRange<Double>, y: Double, size: ClosedRange<Double>, out: Double, at time: Double) {
        let middle = (across.lowerBound + across.upperBound) / 2, half = (across.upperBound - across.lowerBound) / 2
        for index in 0..<count {
            let share = (Double(index) + dice.roll(0.2...0.8)) / Double(count), x = mix(across.lowerBound, across.upperBound, share)
            puffs.append(Puff(place: Vec(x, y + dice.roll(-10...6)), start: time + dice.roll(0...0.05), size: dice.roll(size), drift: Vec((x - middle) / half * out, dice.roll(-52 ... -18))))
        }
    }

    /// Tapped away: he goes in a puff.
    mutating func vanish(at time: Double) {
        let x = part == .up ? place.x + 24 : 196.0, y = part == .up ? 460.0 : 660.0
        part = .gone
        for index in 0..<8 {
            let around = Double(index) / 8 * 2 * .pi
            puffs.append(Puff(place: Vec(x + cos(around) * 46, y + sin(around) * 90), start: time, size: dice.roll(26...42), drift: Vec(cos(around) * 60, sin(around) * 60 - 20)))
        }
    }
}
