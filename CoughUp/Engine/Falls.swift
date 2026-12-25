import Foundation

/// What Josh owes for, in the order it comes out of his pockets.
enum Item: Int, CaseIterable, Codable, Identifiable {
    case ticket, pizza, taxi

    var id: Int { rawValue }
    var name: String { ["Cinema", "Pizza", "Taxi"][rawValue] }
    var price: Int { [14, 12, 16][rawValue] }
    /// Where it sits on him, and how it's turned there.
    var spot: Vec { [Spot.ticket, Spot.pizza, Spot.taxi][rawValue] }
    var tilt: Double { [-0.21, 0, 0.131][rawValue] }

    static let total = allCases.reduce(0) { $0 + $1.price }
}

/// Something in the air, and then on the ground. It's thrown so that it lands where the pile is, bounces twice and stops.
struct Fall {
    enum Kind: String, Codable { case ticket, pizza, taxi, coinA, coinB }

    struct Throw {
        var x: Double, y: Double
        /// How fast it goes up first, how hard it's pulled down, how far it turns, how it lies.
        var up: Double, weight = 1500.0, spin: Double, end: Double
        var hop = 0.2, slide = 14.0
    }

    let kind: Kind, start: Double
    var hasLanded = false
    /// It's on its way for the second time: he's landed in the pile.
    var isKicked = false
    let plan: Throw
    private let from: Vec, turned: Double, turns: Double
    private let across: Double, air: Double, hop: Double, first: Double, second: Double

    init(_ kind: Kind, from: Vec, turned: Double, at time: Double, _ plan: Throw) {
        self.kind = kind
        self.from = from
        self.turned = turned
        self.plan = plan
        start = time
        let drop = max(1, plan.y - from.y)
        air = (plan.up + (plan.up * plan.up + 2 * plan.weight * drop).squareRoot()) / plan.weight
        across = (plan.x - from.x) / air
        hop = (2 * plan.weight * drop).squareRoot() * plan.hop
        first = 2 * hop / plan.weight
        second = first * 0.36
        // It comes round to lie the way it should.
        turns = ((turned + plan.spin - plan.end) / (2 * .pi)).rounded() * 2 * .pi + plan.end
    }

    var lands: Double { start + air }
    var rests: Double { lands + 1.4 }

    /// Where it is, how it's turned, and how squashed.
    func pose(at time: Double) -> (place: Vec, turn: Double, squash: Double) {
        let age = time - start
        if age < air {
            let place = Vec(from.x + across * age, from.y - plan.up * age + plan.weight * age * age / 2)
            return (place, mix(turned, turns, age / air * 0.93), 0)
        }
        let after = age - air
        var y = plan.y
        if after < first {
            y -= hop * after - plan.weight * after * after / 2
        } else if after < first + second {
            let t = after - first
            y -= hop * 0.36 * t - plan.weight * t * t / 2
        }
        let turn = mix(mix(turned, turns, 0.93), turns, easeOut(after / (first + second + 0.02)))
        return (Vec(plan.x + plan.slide * (1 - exp(-after * 4.5)), y), turn, after < 0.42 ? exp(-after * 11) * cos(after * 30) : 0)
    }
}

extension Item {
    var kind: Fall.Kind { [.ticket, .pizza, .taxi][rawValue] }

    var plan: Fall.Throw {
        switch self {
        case .ticket: Fall.Throw(x: 214, y: 740, up: 330, weight: 1050, spin: 7.2, end: 0.9, hop: 0.1, slide: 8)
        case .pizza: Fall.Throw(x: 262, y: 742, up: 330, spin: 7.4, end: 1.25, hop: 0.13, slide: 9)
        case .taxi: Fall.Throw(x: 318, y: 730, up: 300, spin: 6.4, end: 0, hop: 0.3, slide: 22)
        }
    }

    /// Some change comes with it, and lands round it.
    var coins: (count: Int, across: ClosedRange<Double>) {
        [(4, 170...300), (4, 190...350), (7, 176...372)][rawValue]
    }
}
