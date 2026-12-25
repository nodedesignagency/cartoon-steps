// Checks the engine, then writes the demo's frames for preview.html.
// ./build/preview [fps]            build/frames.json, the whole demo
// ./build/preview at 1.2 8.4 ...   build/frames.json, those moments only. CALM=1 is Reduce Motion.
import Foundation

let isCalm = ProcessInfo.processInfo.environment["CALM"] != nil
var failures = 0
func check(_ ok: Bool, _ what: @autoclosure () -> String) { if !ok { print("✗", what()); failures += 1 } }

struct Shot: Codable { var frame: Frame, touch: Demo.Touch? }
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
var stage = Stage(), before: Frame?, log: [String] = [], sums: [Int] = []
stage.isCalm = isCalm
for step in 0...Int(Demo.length * 120) {
    let time = Double(step) / 120
    Demo.play(&stage, to: time)
    for beat in stage.beats where beat != .tick && beat != .coin { log.append(String(format: "%.2f ", time) + "\(beat)") }
    stage.beats = []
    let frame = stage.frame
    if sums.last != frame.sum { sums.append(frame.sum) }
    if stage.place == .hanging {
        let crown = frame.joints[Limb.head.rawValue].root
        check(crown.x > 10 && crown.x < 300, "his neck is at \(Int(crown.x)) at \(time)")
        check(frame.joints.allSatisfy { $0.root.x.isFinite && abs($0.turn) < 4.5 && $0.stretch > 0.5 && $0.stretch < 1.7 }, "a limb goes wild at \(time)")
    }
    if let before, !isCalm {
        for index in 1..<bones.count where !before.pieces.isEmpty || before.shadow.y > 0 {
            let far = (frame.joints[index].root - before.joints[index].root).length
            check(far < 75 || stage.place == .home, "\(bones[index].limb) jumps \(Int(far)) at \(time)")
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
check(half.frame.pockets.count == 1 && half.frame.isPizzaIn && half.frame.struck[0] == 1, "coming back, his pockets are wrong")
// Going back at any moment works, even in mid-fall.
for wait in stride(from: 0.05, to: 1.2, by: 0.05) {
    var early = Stage()
    early.advance(to: 1); early.open(); early.advance(to: 1 + wait); early.leave(); early.advance(to: 3 + wait)
    check(early.place == .home, "going back after \(wait) leaves him hanging")
}
var kind = Stage()
kind.advance(to: 1); kind.open(); kind.advance(to: 3); kind.letOff(); kind.advance(to: 5)
check(kind.frame.sum == 0 && kind.frame.settled == 1 && kind.frame.title.text == "You let him off", "letting him off doesn't")
if failures > 0 { print("\(failures) failed"); exit(1) }
print("engine ok")

let arguments = CommandLine.arguments.dropFirst()
let fps = Double(arguments.first ?? "") ?? 60
let times = arguments.first == "at" ? arguments.dropFirst().compactMap(Double.init) : (0..<Int(Demo.length * fps)).map { Double($0) / fps }
let encoder = JSONEncoder()
encoder.nonConformingFloatEncodingStrategy = .throw
try! encoder.encode(shoot(times)).write(to: URL(fileURLWithPath: "build/frames.json"))
