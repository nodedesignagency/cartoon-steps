import UIKit

/// What it feels like in the hand.
@MainActor
final class Hands {
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private let heavy = UIImpactFeedbackGenerator(style: .heavy)

    func prepare() {
        for hand in [light, soft, rigid, heavy] { hand.prepare() }
    }

    func feel(_ beat: Stage.Beat) {
        switch beat {
        case .tap, .lend: light.impactOccurred(intensity: 0.6)
        // The arm runs out, with all of him on the end of it.
        case .caught: heavy.impactOccurred()
        case .grab: soft.impactOccurred(intensity: 0.7)
        case .tick: soft.impactOccurred(intensity: 0.5)
        case .out: rigid.impactOccurred(intensity: 0.6)
        case .land(.ticket): light.impactOccurred(intensity: 0.8)
        case .land(.pizza): soft.impactOccurred()
        case .land(.taxi): heavy.impactOccurred()
        case .coin: light.impactOccurred(intensity: 0.3)
        case .done: rigid.impactOccurred(intensity: 0.8)
        case .letGo: light.impactOccurred(intensity: 0.7)
        // All of him, on his head.
        case .crash: heavy.impactOccurred()
        case .up: soft.impactOccurred(intensity: 0.8)
        case .brush: light.impactOccurred(intensity: 0.35)
        case .hop: rigid.impactOccurred(intensity: 0.55)
        case .fall, .whistle: break
        }
    }
}
