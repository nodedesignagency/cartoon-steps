import Foundation

/// One bone, as it is now: where it turns, how far it's turned since it was drawn, how far it's stretched.
struct Joint: Equatable, Codable {
    var root = Vec(0, 0), turn = 0.0, stretch = 1.0
    /// How it's getting there. Only the engine needs these.
    var raw = 0.0, speed = 0.0, give = 0.0

    enum CodingKeys: CodingKey { case root, turn, stretch }

    init(root: Vec = Vec(0, 0)) { self.root = root }

    static func == (a: Joint, b: Joint) -> Bool { a.root == b.root && a.turn == b.turn && a.stretch == b.stretch }
}

/// How a limb follows the one above it.
struct Way {
    /// How fast it answers, how soon it stops, how much of the limb above it takes on.
    let pace: Double, drag: Double, follow: Double
    /// How far a jolt across and a jolt down throw it, and how far it can go.
    let across: Double, down: Double, limit: Double

    init(_ pace: Double, _ drag: Double, follow: Double = 1, across: Double = 0, down: Double = 0, limit: Double) {
        self.pace = pace
        self.drag = drag
        self.follow = follow
        self.across = across
        self.down = down
        self.limit = limit
    }

    func pull(_ joint: inout Joint, to wanted: Double, jolt: Vec, _ dt: Double) {
        let draw: Double = pace * pace * (wanted - joint.raw)
        let brake: Double = 2 * drag * pace * joint.speed
        let thrown: Double = across * jolt.x + down * jolt.y
        joint.speed += (draw - brake + thrown) * dt
        joint.raw += joint.speed * dt
        joint.turn = limit * tanh(joint.raw / limit)
    }
}

/// Josh in one of his other poses. The first stick is planted, and the rest hang off it.
struct Rag {
    let sticks: [Stick]
    private let ways: [String: Way]
    private(set) var joints: [Joint]
    private var before = Vec(0, 0), last: Vec, jolt = Vec(0, 0)

    init(_ sticks: [Stick], _ ways: [String: Way]) {
        self.sticks = sticks
        self.ways = ways
        joints = sticks.map { Joint(root: $0.from) }
        last = sticks[0].from
    }

    static let heap = Rag(Stick.heap, [
        "legL": Way(15, 0.22, down: 0.0002, limit: 0.12), "kneeL": Way(14, 0.2, down: -0.0004, limit: 0.2),
        "shinL": Way(13, 0.18, down: 0.0006, limit: 0.4), "footL": Way(15, 0.16, down: 0.0009, limit: 0.6),
        "legR": Way(15, 0.22, down: -0.0002, limit: 0.12), "kneeR": Way(14, 0.2, down: 0.0004, limit: 0.2),
        "shinR": Way(13, 0.18, down: -0.0006, limit: 0.4), "footR": Way(15, 0.16, down: -0.0009, limit: 0.6),
        "head": Way(20, 0.4, limit: 0.05), "hair": Way(14, 0.2, down: 0.0003, limit: 0.12),
        "arm": Way(20, 0.4, limit: 0.04), "palm": Way(15, 0.2, down: -0.0005, limit: 0.3),
    ])

    static let upright = Rag(Stick.upright, [
        "shin": Way(24, 0.5, across: -0.0005, limit: 0.2), "thigh": Way(22, 0.45, across: -0.0004, limit: 0.2),
        "back": Way(16, 0.36, follow: 0.9, across: -0.0008, limit: 0.3), "head": Way(13, 0.3, follow: 0.9, across: -0.0008, limit: 0.4),
        "hair": Way(11, 0.18, across: -0.0012, limit: 0.6),
        "upperL": Way(12, 0.24, follow: 0.8, across: 0.001, down: 0.0010, limit: 0.7), "foreL": Way(12.5, 0.2, down: 0.0008, limit: 0.7), "handL": Way(13, 0.2, down: 0.0008, limit: 0.8),
        "upperR": Way(16, 0.32, follow: 0.9, down: -0.0003, limit: 0.3), "foreR": Way(18, 0.4, down: 0.0002, limit: 0.4), "handR": Way(22, 0.4, limit: 0.6),
        "thigh2": Way(13, 0.24, follow: 0.8, across: 0.0004, down: -0.0006, limit: 0.4), "shin2": Way(13, 0.2, down: 0.0010, limit: 0.6), "foot2": Way(15, 0.18, down: -0.0008, limit: 0.7),
    ])

    /// `root` is where the planted end is, and `poses` how some of the sticks are held, on top of following.
    mutating func step(_ dt: Double, root: Vec, poses: [String: Double] = [:]) {
        let speed = (root - last) / dt, felt = (speed - before) / dt
        last = root
        before = speed
        jolt += (felt - jolt) * 0.3
        let hit = Vec(clamp(jolt.x, -12000, 12000), clamp(jolt.y, -12000, 12000))
        joints[0].root = root
        for index in 1..<sticks.count {
            let stick = sticks[index], above = joints[stick.parent], base = sticks[stick.parent].from
            joints[index].root = above.root + (stick.from - base).turned(by: above.turn)
            guard let way = ways[stick.name] else {
                joints[index].turn = above.turn
                continue
            }
            way.pull(&joints[index], to: way.follow * above.turn + (poses[stick.name] ?? 0), jolt: hit, dt)
        }
    }

    /// Gives one limb a knock.
    mutating func kick(_ name: String, _ speed: Double) {
        guard let index = sticks.firstIndex(where: { $0.name == name }) else { return }
        joints[index].speed += speed
    }
}
