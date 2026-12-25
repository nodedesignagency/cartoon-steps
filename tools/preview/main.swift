// Checks the engine, then writes the demo's frames for preview.html.
// ./build/preview [fps]            build/frames.json, the whole demo
// ./build/preview at 1.2 8.4 ...   build/frames.json, those moments only. CALM=1 is Reduce Motion.
import Foundation

let isCalm = ProcessInfo.processInfo.environment["CALM"] != nil
var failures = 0
func check(_ ok: Bool, _ what: @autoclosure () -> String) { if !ok { print("✗", what()); failures += 1 } }

struct Shot: Codable { var frame: Frame, touch: Demo.Touch? }
extension Frame { var hanging: [Joint] { figures.first { $0.net == .legs && $0.art != "hand" }?.joints ?? [] } }
func shoot(_ times: [Double]) -> [Shot] {
    var stage = Stage(), shots: [Shot] = []
    stage.isCalm = isCalm
    for time in times.sorted() {
        Demo.play(&stage, to: time)
        let frame = stage.frame
        shots.append(Shot(frame: frame, touch: Demo.touch(at: time, fist: frame.fist)))
    }
    return shots
}

// The whole demo: everything's paid in order, nobody leaves the screen, and nothing jumps.
struct Sound: Codable { var time: Double, name: String }
var stage = Stage(), before: Frame?, log: [String] = [], sums: [Int] = [], sounds: [Sound] = []
stage.isCalm = isCalm
for step in 0...Int(Demo.length * 120) {
    let time = Double(step) / 120
    Demo.play(&stage, to: time)
    for beat in stage.beats {
        if beat != .tick, beat != .coin { log.append(String(format: "%.2f ", time) + "\(beat)".replacingOccurrences(of: "preview.Item.", with: "")) }
        sounds.append(Sound(time: time, name: "\(beat)".replacingOccurrences(of: "preview.Item.", with: "")))
    }
    stage.beats = []
    let frame = stage.frame
    if sums.last != frame.sum { sums.append(frame.sum) }
    if stage.place == .hanging {
        let crown = frame.hanging[Limb.head.rawValue].root
        check(crown.x > 10 && crown.x < 300, "his neck is at \(Int(crown.x)) at \(time)")
        check(frame.hanging.allSatisfy { $0.root.x.isFinite && abs($0.turn) < 4.5 && $0.stretch > 0.5 && $0.stretch < 1.7 }, "a limb goes wild at \(time)")
    }
    if let before, !isCalm {
        for (old, new) in zip(before.figures, frame.figures) where old.net == new.net && old.art == new.art {
            for index in old.joints.indices {
                let far = (new.joints[index].root - old.joints[index].root).length
                check(far < 75, "\(new.art)'s bone \(index) jumps \(Int(far)) at \(time)")
                check(abs(new.joints[index].turn) < 4.5, "\(new.art)'s bone \(index) spins at \(time)")
            }
            check(new.size.y > 0.3 && new.size.y < 1.6, "he's \(new.size.y) tall at \(time)")
        }
        check(abs(frame.sumPlace - before.sumPlace) < 0.12, "the number jumps at \(time)")
    }
    before = frame
}
print(log.joined(separator: "\n"))
print("the number:", sums.map(String.init).joined(separator: " "))
check(sums.first == 42 && sums.last == 42 && sums.contains(28) && sums.contains(16) && sums.contains(0), "the number doesn't go 42, 28, 16, 0, 42")
check(stage.place == .home && !stage.isSettled, "the demo doesn't end where it began")

// The button does it in three goes.
var pressed = Stage()
pressed.advance(to: 1); pressed.open(); pressed.advance(to: 3)
check(pressed.place == .hanging, "he isn't hanging two seconds after his row is tapped")
for want in [28, 16, 0] {
    pressed.shake()
    pressed.advance(to: pressed.time + 4)
    check(pressed.owed == want, "after a press he owes \(pressed.owed), not \(want)")
}
// Holding him still gets nothing. Neither does a gentle drag.
var still = Stage()
still.advance(to: 1); still.open(); still.advance(to: 3); still.grab()
for i in 0..<600 { still.drag(Vec(30 * sin(Double(i) / 60 * 1.5), 0)); still.advance(to: 3 + Double(i) / 60) }
check(still.owed == 42, "he pays without being shaken")
// Leaving half-way keeps what he's paid, and coming back finds the rest in his pockets.
var half = Stage()
half.advance(to: 1); half.open(); half.advance(to: 3); half.shake(); half.advance(to: 7); half.leave(); half.advance(to: 9)
check(half.place == .home && half.owed == 28 && half.reason == "Pizza, taxi", "going back loses what he paid")
half.open(); half.advance(to: 11)
check(half.frame.pockets.count == 1 && half.frame.figures[0].art == "legs-full" && half.frame.struck[0] == 1, "coming back, his pockets are wrong")
// Going back at any moment works, even in mid-fall.
for wait in stride(from: 0.05, to: 1.2, by: 0.05) {
    var early = Stage()
    early.advance(to: 1); early.open(); early.advance(to: 1 + wait); early.leave(); early.advance(to: 3 + wait)
    check(early.place == .home, "going back after \(wait) leaves him hanging")
}
var kind = Stage()
kind.advance(to: 1); kind.open(); kind.advance(to: 3); kind.letOff(); kind.advance(to: 5)
kind.letGo(); kind.advance(to: 5.1)
check(kind.place == .leaving, "let off with things in his pockets, he's dropped all the same")
kind = Stage()
kind.advance(to: 1); kind.open(); kind.advance(to: 3); kind.letOff(); kind.advance(to: 5)
check(kind.frame.sum == 0 && kind.frame.settled == 1 && kind.frame.title.text == "You let him off", "letting him off doesn't")
// Paid up and let go, he ends on the list with his things on the ground. A tap takes him there sooner.
func paidUp() -> Stage {
    var stage = Stage()
    stage.advance(to: 1); stage.open(); stage.advance(to: 3)
    for _ in Item.allCases { stage.shake(); stage.advance(to: stage.time + 4) }
    stage.letGo()
    return stage
}
if !isCalm {
    var dropped = paidUp(), from = dropped.time, parts: [String] = []
    while dropped.place == .ending, dropped.time < from + 12 {
        dropped.advance(to: dropped.time + 0.02)
        let art = dropped.frame.figures.first?.art ?? "nothing"
        if parts.last != art { parts.append(art) }
    }
    print("let go:", parts.joined(separator: ", "), String(format: "in %.1f seconds", dropped.time - from))
    check(parts.filter { $0 != "up-blink" }.prefix(4) == ["legs-empty", "legs-dropped", "heap", "up"], "the ending's out of order")
    dropped.advance(to: dropped.time + 3)
    check(dropped.place == .home && dropped.isResting && dropped.frame.pieces.count >= 3 && dropped.frame.figures.isEmpty, "his things aren't on the ground")
    check(dropped.frame.pieces.allSatisfy { $0.place.x > 0 && $0.place.x < 393 && $0.place.y > 700 && $0.place.y < 772 }, "something landed off the ground")
    dropped.lend(); dropped.advance(to: dropped.time + 2)
    check(dropped.owed == 42 && dropped.frame.pieces.isEmpty && dropped.frame.peek.lift > 0.9, "lending again doesn't start over")
    dropped.open(); dropped.advance(to: dropped.time + 3)
    check(dropped.place == .hanging && dropped.frame.figures[0].art == "legs-full", "he isn't back with his pockets full")
    for wait in stride(from: 0.05, to: 7, by: 0.35) {
        var early = paidUp()
        early.advance(to: early.time + wait); early.skip(); early.advance(to: early.time + 7)
        check(early.place == .home && early.frame.home[5] == 1, "tapping \(wait) after he's let go leaves it stuck")
    }
}
if failures > 0 { print("\(failures) failed"); exit(1) }
print("engine ok")

let arguments = CommandLine.arguments.dropFirst()
let fps = Double(arguments.first ?? "") ?? 60
let times = arguments.first == "at" ? arguments.dropFirst().compactMap(Double.init) : (0..<Int(Demo.length * fps)).map { Double($0) / fps }
try! JSONEncoder().encode(sounds).write(to: URL(fileURLWithPath: "build/sounds.json"))
let encoder = JSONEncoder()
encoder.nonConformingFloatEncodingStrategy = .throw
try! encoder.encode(shoot(times)).write(to: URL(fileURLWithPath: "build/frames.json"))
