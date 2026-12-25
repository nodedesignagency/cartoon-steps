import Accessibility
import Observation
import SwiftUI
import UIKit

/// Runs the stage in time with the screen, and keeps what the views read apart, so that the buttons aren't
/// drawn again every time Josh swings.
@MainActor
@Observable
final class Show {
    private(set) var frame = Frame()
    /// Which screen it is, and what can be done on it.
    private(set) var place = Stage.Place.home
    private(set) var owed = Item.total
    private(set) var reason = ""
    private(set) var isSettled = false
    /// How far in the buttons are, on his screen and on the list, and how far his have turned into the last one.
    private(set) var bill = [Double](repeating: 0, count: 8)
    private(set) var list = 0.0
    private(set) var settled = 0.0
    /// What the last button says.
    private(set) var goodbye = ""
    private(set) var peek = Frame.Peek()
    /// How far the screen's been knocked down.
    private(set) var thud = 0.0
    private(set) var isQuiet = false
    private(set) var touch: Demo.Touch?

    let isDemo: Bool
    @ObservationIgnored private var stage = Stage()
    @ObservationIgnored private var clock = 0.0
    @ObservationIgnored private var ticker: Ticker?
    @ObservationIgnored private let hands = Hands()
    /// Only made once it's needed: it opens every sound.
    @ObservationIgnored private lazy var noise = Noise()
    /// Where the finger was when he was picked up.
    @ObservationIgnored private var from = Vec(0, 0)

    /// `opening` is COUGHUP_OPEN: `josh` or `paid` opens further in.
    init(isDemo: Bool = false, opening: String? = nil) {
        self.isDemo = isDemo
        if let opening, opening == "josh" || opening == "paid" {
            stage.advance(to: 1)
            stage.open()
            stage.advance(to: 4)
            if opening == "paid" {
                for _ in Item.allCases {
                    stage.shake()
                    stage.advance(to: stage.time + 4)
                }
            }
            stage.beats = []
            clock = stage.time
        }
        isQuiet = Noise.isQuiet
        frame = stage.frame
        reason = stage.reason
    }

    // MARK: What the hand does

    func open() { act { $0.open() } }
    func leave() { act { $0.leave() } }
    func letGo() { act { $0.letGo() } }
    func skip() { act { $0.skip() } }
    func shake() { act { $0.shake() } }
    func letOff() { act { $0.letOff() } }
    func markPaid() { act { $0.markPaid() } }
    func lend() { act { $0.lend() } }

    /// `far` is how far the finger has gone since it came down, in the drawing's points.
    func pull(_ far: Vec) {
        guard stage.place == .hanging else { return }
        act { stage in
            if !stage.isHeld {
                from = far
                stage.grab()
            }
            stage.drag(far - from)
        }
    }

    func hush() {
        Noise.isQuiet.toggle()
        isQuiet = Noise.isQuiet
    }

    func release() { act { $0.release() } }

    private func act(_ change: (inout Stage) -> Void) {
        guard !isDemo else { return }
        change(&stage)
        publish()
        start()
    }

    // MARK: Time

    func start() {
        if ticker == nil { ticker = Ticker { [weak self] step in self?.advance(by: step) } }
        ticker?.start()
        hands.prepare()
        _ = noise
    }

    func stop() { ticker?.stop() }

    private func advance(by step: Double) {
        clock += step
        stage.isCalm = UIAccessibility.isReduceMotionEnabled
        if isDemo {
            if clock >= Demo.length {
                clock -= Demo.length
                stage = Stage()
                stage.isCalm = UIAccessibility.isReduceMotionEnabled
            }
            Demo.play(&stage, to: clock)
        } else {
            stage.advance(to: clock)
        }
        publish()
        // On the list nothing moves, so nothing's drawn.
        if stage.isResting, !isDemo { stop() }
    }

    private func publish() {
        for beat in stage.beats {
            hands.feel(beat)
            noise.play(beat)
            if case .land(let item) = beat {
                AccessibilityNotification.Announcement("Josh paid \(item.price) dollars for the \(item.name.lowercased()). \(stage.owed) to go.").post()
            }
            if beat == .crash { AccessibilityNotification.Announcement("You dropped him on his head. He's fine. You kept his shoe.").post() }
        }
        stage.beats = []
        let next = stage.frame
        if next != frame { frame = next }
        // Only what's changed: whatever's set here is drawn again.
        if stage.place != place { place = stage.place }
        if stage.owed != owed { owed = stage.owed }
        if stage.reason != reason { reason = stage.reason }
        if stage.isSettled != isSettled { isSettled = stage.isSettled }
        if next.bill != bill { bill = next.bill }
        if next.settled != settled { settled = next.settled }
        if next.goodbye != goodbye { goodbye = next.goodbye }
        if next.peek != peek { peek = next.peek }
        if next.thud != thud { thud = next.thud }
        if next.home[5] != list { list = next.home[5] }
        let touch = isDemo ? Demo.touch(at: clock, fist: next.fist) : nil
        if touch != self.touch { self.touch = touch }
    }
}

/// Says how long it's been, every time the screen's about to be drawn.
@MainActor
final class Ticker: NSObject {
    private let tell: (Double) -> Void
    private var link: CADisplayLink?
    private var last: CFTimeInterval?

    init(_ tell: @escaping (Double) -> Void) { self.tell = tell }

    func start() {
        guard link == nil else { return }
        let link = CADisplayLink(target: self, selector: #selector(tick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
        last = nil
    }

    @objc private func tick(_ link: CADisplayLink) {
        // After a hiccup it goes on from where it was, rather than jump.
        let step = last.map { min(link.targetTimestamp - $0, 0.05) } ?? 0
        last = link.targetTimestamp
        tell(step)
    }
}
