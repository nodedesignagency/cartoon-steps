import Foundation

/// What can happen, and what it looks like at any moment.
struct Stage {
    enum Place { case home, arriving, hanging, leaving, ending }
    enum Outcome { case owes, paid, letOff }

    /// Something to feel in the hand, and to hear.
    enum Beat: Equatable {
        case tap, fall, caught, grab, tick, out, land(Item), coin, done, lend
        case letGo, crash, up, brush, hop
        /// Which note of the tune.
        case whistle(Int)
    }

    static let step = 1.0 / 240
    /// How much shaking each thing takes.
    private static let price = [0.8, 1.05, 1.45]

    private(set) var time = 0.0
    private(set) var place = Place.home
    private(set) var outcome = Outcome.owes
    private(set) var paid: Set<Item> = []
    /// With Reduce Motion he fades in, and hardly swings.
    var isCalm = false
    var beats: [Beat] = []

    private var since = 0.0, homeSince = 0.05
    private var josh = Josh(), hold = Josh.Hold.away
    private var falls: [Fall] = [], coinsDown = 0
    private var landing: Landing?, thud = (at: -9.0, size: 0.0), lent = -9.0

    // The hand, or the button that does it for you
    private var finger: Vec?, shaking: Double?
    private var aim = Vec(0, 0), aimSpeed = Vec(0, 0), effort = 0.0, wanted: Double?, held = 0.0, ticked = 0.0, wasGoing = Vec(0, 0)
    private var isReminded = false, hasShaken = false
    private var slipped: Double?

    // What's shown
    private var count = (from: Item.total, to: Item.total, since: -9.0), knocked = -9.0
    private var struckAt: [Item: Double] = [:], settledAt: Double?
    private var title = (old: "", new: "Josh owes you", since: -9.0)
    private var message = (text: "", symbol: "", since: -9.0, until: -9.0)
    private var shockUntil = -9.0, calmSince = 0.0, blinkAt = 2.0, whistleAt = 0.0
    private var notes: [Double] = [], whistled = 0, dice = Dice(7)

    // Him behind the ground
    private var peek = Frame.Peek(), peekSpeed = 0.0, isPeeking = false, peekAt = 0.75, peekBlinkAt = 2.4, spots = 0

    var owed: Int { outcome == .owes ? Item.allCases.filter { !paid.contains($0) }.reduce(0) { $0 + $1.price } : 0 }
    var isSettled: Bool { outcome != .owes }
    /// What's left to pay for, or once it's settled, what it was: "Pizza, taxi".
    var reason: String {
        let left = Item.allCases.filter { isSettled || !paid.contains($0) }.map(\.name)
        return ([left.first ?? ""] + left.dropFirst().map { $0.lowercased() }).joined(separator: ", ")
    }
    var isHeld: Bool { finger != nil }
    /// Nothing's moving, and nothing will until it's touched.
    var isResting: Bool { place == .home && isSettled && time > homeSince + 1.6 && time > count.since + 1 && landing == nil }
    /// There's nothing left in his pockets, so there's a pile to drop him on, or there was.
    private var canLand: Bool { outcome == .paid && paid.count == Item.allCases.count && !isCalm }

    // MARK: What can happen

    /// Josh's row in the list.
    mutating func open() {
        guard place == .home, time > homeSince, !isSettled else { return }
        beats.append(.tap)
        go(.arriving)
        josh = Josh()
        hold = .away
        (hasShaken, isReminded, effort, wanted, slipped) = (false, false, 0, nil, nil)
        falls = []
        landing = nil
        coinsDown = 0
        isPeeking = false
        notes = []
        message = ("", "", -9, -9)
        if isCalm {
            josh.hang()
            hold = .free
        }
    }

    /// The back button: up and away.
    mutating func leave() {
        guard place == .hanging || place == .arriving else { return }
        beats.append(isSettled ? .done : .tap)
        go(.leaving)
        finger = nil
        shaking = nil
        message.until = min(message.until, time)
        // Whatever's still in the air has been paid.
        for index in falls.indices where !falls[index].hasLanded {
            falls[index].hasLanded = true
            land(falls[index])
        }
        homeSince = time + (isCalm ? 0.15 : 0.4)
    }

    /// "Let him go". If he's paid with what was in his pockets, he's dropped on it.
    mutating func letGo() {
        guard place == .hanging, canLand, !josh.isDropped else { return leave() }
        beats.append(.done)
        go(.ending)
        finger = nil
        shaking = nil
        message.until = min(message.until, time)
        homeSince = .greatestFiniteMagnitude
        for index in falls.indices where !falls[index].hasLanded {
            falls[index].hasLanded = true
            land(falls[index])
        }
    }

    /// A tap while he's getting up: on to the list.
    mutating func skip() {
        guard place == .ending, landing?.part == .heap || landing?.part == .up else { return }
        beats.append(.tap)
        landing?.vanish(at: time)
        message.until = min(message.until, time)
        homeSince = min(homeSince, time + 0.1)
    }

    mutating func grab() {
        guard place == .hanging else { return }
        finger = Vec(0, 0)
        shaking = nil
        held = time
        aim = Vec(0, 0)
        beats.append(.grab)
        if !hasShaken { message.until = min(message.until, time) }
    }

    /// How far the finger has gone since it came down.
    mutating func drag(_ far: Vec) {
        guard finger != nil else { return }
        finger = far
    }

    mutating func release() { finger = nil }

    /// "Shake him": as much shaking as the next thing takes.
    mutating func shake() {
        guard place == .hanging, finger == nil, shaking == nil else { return }
        shaking = time
        held = time
        beats.append(.grab)
        if !hasShaken { message.until = min(message.until, time) }
    }

    mutating func letOff() { settle(.letOff) }
    mutating func markPaid() { settle(.paid) }

    /// Starts again, from the list.
    mutating func lend() {
        guard place == .home, isSettled else { return }
        beats.append(.lend)
        lent = time
        peekAt = time + 0.7
        outcome = .owes
        paid = []
        struckAt = [:]
        settledAt = nil
        title = ("", "Josh owes you", -9)
        count = (0, Item.total, time)
        knocked = time
    }

    // MARK: Time

    mutating func advance(to end: Double) {
        while time + Self.step <= end + 1e-9 { tick() }
    }

    private mutating func tick() {
        let dt = Self.step
        time += dt
        hide(dt)
        let age = time - since

        switch place {
        case .home:
            tidy()
            return
        case .ending: finish(dt, age)
        case .arriving:
            if hold == .away, age > 0.1 {
                hold = .falling
                beats.append(.fall)
                josh.push(Vec(0, 500))
            }
            if hold == .falling, josh.pull.y >= 0 {
                hold = .caught
                beats.append(.caught)
                knocked = time
                thud = (time, 3)
                shockUntil = time + 0.75
                place = .hanging
                // It shakes a coin out of him.
                drop(coins: 1, across: 296...297, from: Spot.pizza, seed: 40)
            } else if hold == .free, age > 0.4 {
                place = .hanging
            }
            if place == .hanging {
                calmSince = shockUntil
                whistleAt = max(time, shockUntil) + 0.7
                blinkAt = max(time, shockUntil) + 0.25
                if !hasShaken { say("Grab him and shake", "hand.raised.fill", at: time + 1.7, for: 60) }
            }
        case .leaving:
            if !isCalm { hold = age < 0.1 ? .finger(Vec(0, 16)) : .rising }
            if josh.pull.y < -Josh.height || (isCalm && age > 0.3) {
                place = .home
                hold = .away
                falls = []
                return
            }
        case .hanging: pull(dt)
        }

        josh.step(dt, time: time, hold: hold, loose: loose, sway: isCalm ? 0 : 1)
        for index in falls.indices where !falls[index].hasLanded && falls[index].lands <= time {
            falls[index].hasLanded = true
            land(falls[index])
        }
        if place == .hanging { live() }
    }

    /// Down he goes.
    private mutating func finish(_ dt: Double, _ age: Double) {
        if age < 0.12 {
            // Up a little first.
            hold = .finger(Vec(0, -15))
        } else {
            if !josh.isDropped {
                josh.drop()
                landing = Landing(at: time)
                beats.append(.letGo)
            }
            // The hand stays a moment with his shoe in it.
            hold = age < 0.62 ? .finger(Vec(-3, -20)) : josh.pull.y < -Josh.height ? .away : .rising
        }
        guard landing != nil else { return }
        if landing!.part == .dropping, josh.crown.y > 740 {
            josh.stop()
            if landing!.crumple(dt) {
                landing!.crash(at: time)
                beats.append(.crash)
                thud = (time, 7)
                knocked = time
                kick()
                say("You kept his shoe", "hand.raised.fill", at: time + 0.25, for: 1.05)
            }
        }
        let new = landing!.step(dt, time: time)
        if new.contains(.hop) { thud = (time, 1.6) }
        beats += new
        if landing!.isLeaving { homeSince = min(homeSince, time) }
        if landing!.part == .gone, time > homeSince + 0.1 {
            place = .home
            hold = .away
        }
    }

    /// He's landed on the pile, so it goes everywhere.
    private mutating func kick() {
        var dice = Dice(91)
        let spots: [Fall.Kind: (x: Double, y: Double, up: Double)] = [.ticket: (62, 740, 300), .pizza: (338, 736, 380), .taxi: (278, 734, 430)]
        for (index, fall) in falls.enumerated() {
            let now = fall.pose(at: time), spot = spots[fall.kind] ?? (dice.roll(24...372), dice.roll(724...752), dice.roll(240...470))
            var plan = fall.plan
            plan.x = spot.x
            plan.y = spot.y
            plan.up = spot.up
            plan.spin = (dice.roll() > 0.5 ? 1 : -1) * dice.roll(5...7.5)
            plan.slide = dice.roll(-6...6)
            falls[index] = Fall(fall.kind, from: now.place, turned: now.turn, at: time + dice.roll(0...0.03), plan)
            falls[index].isKicked = true
        }
    }

    /// On the list: he comes up for a look, and ducks, and comes up somewhere else.
    private mutating func hide(_ dt: Double) {
        if place == .home, !isSettled, time > max(homeSince + 0.75, peekAt) {
            if isPeeking {
                isPeeking = false
                peekAt = time + 0.55
            } else {
                isPeeking = true
                spots += 1
                peek.x = [300.0, 250, 306, 274][spots % 4]
                peekAt = time + dice.roll(3.4...5.6)
                peekBlinkAt = time + dice.roll(0.9...1.6)
            }
        }
        let pace = isPeeking ? 17.0 : 30, drag = isPeeking ? 0.44 : 0.9
        let draw: Double = pace * pace * ((isPeeking ? 1 : 0) - peek.lift), brake: Double = 2 * drag * pace * peekSpeed
        peekSpeed += (draw - brake) * dt
        peek.lift += peekSpeed * dt
        // Still enough: a list that isn't moving isn't drawn.
        if abs(peekSpeed) < 0.02, abs(peek.lift - (isPeeking ? 1 : 0)) < 0.002 { (peek.lift, peekSpeed) = (isPeeking ? 1 : 0, 0) }
        if time > peekBlinkAt + 0.12 { peekBlinkAt = time + dice.roll(1.6...3.4) }
        peek.isBlinking = time > peekBlinkAt
    }

    /// Whatever's left over from him, once he's gone.
    private mutating func tidy() {
        if let landing, landing.puffs.allSatisfy({ time > $0.start + 0.7 }) { self.landing = nil }
        if !isSettled, time > lent + 0.25, !falls.isEmpty { falls = [] }
        for index in falls.indices where !falls[index].hasLanded && falls[index].lands <= time { falls[index].hasLanded = true }
    }

    /// The hand pulls him about, and things come loose.
    private mutating func pull(_ dt: Double) {
        if hold == .caught, (finger != nil || shaking != nil || time > since + 1.6) { hold = .free }
        var raw = finger
        if let start = shaking {
            raw = Self.path(for: next, at: time - start)
            if raw == nil { shaking = nil }
        }
        guard let raw else {
            if hold != .caught { hold = .free }
            aimSpeed = aimSpeed * 0.9
            aim = Vec(0, 0)
            effort = max(0, effort - 0.35 * dt)
            return
        }
        let going: Vec = (raw - aim) / dt
        aimSpeed += (going - aimSpeed) * 0.08
        aim = raw
        let grip = smooth((time - held) / 0.25), much = isCalm ? 0.3 : 1
        // It gives, but only so far: he mustn't go through the ground, or up into the island.
        let across = rubber(raw.x, limit: 72) - 5 * grip, down = raw.y > 0 ? rubber(raw.y, limit: 34) : rubber(raw.y, limit: 20)
        hold = .finger(Vec(across, down + 13 * grip) * much)

        let pace = aimSpeed.length
        if pace > 210 {
            shockUntil = max(shockUntil, time + 0.34)
            hasShaken = true
        }
        // Each time it turns round, he feels it, and so do you.
        let isTurning = (josh.speed * wasGoing).sum() < 0 && time > ticked + 0.12
        if abs(josh.speed.x) + abs(josh.speed.y) > 60 { wasGoing = josh.speed }
        if isTurning, pace > 120 || effort > 0.2 {
            ticked = time
            beats.append(.tick)
        }
        guard let next, outcome == .owes else { return }
        effort = max(0, effort + (pace > 120 ? min(1.4, (pace - 120) / 300) : -0.35) * dt)
        if effort > 0.35, !isReminded {
            isReminded = true
            say("Reminder sent", "bell.fill", at: time, for: 1.5)
        }
        if effort > Self.price[next.rawValue] {
            wanted = wanted ?? time
            if isTurning || time > wanted! + 0.25 { shed(next) }
        }
    }

    /// The first thing that's still in his pockets.
    private var next: Item? { Item.allCases.first { item in !falls.contains { $0.kind == item.kind } && !paid.contains(item) } }

    private mutating func shed(_ item: Item) {
        effort = 0
        wanted = nil
        isReminded = false
        shockUntil = time + 0.8
        beats.append(.out)
        let hips = josh[.hips].turn
        falls.append(Fall(item.kind, from: josh.place(item.spot, on: .hips), turned: hips + Spot.lean + item.tilt, at: time, item.plan))
        drop(coins: item.coins.count, across: item.coins.across, from: item.spot, seed: UInt64(item.rawValue + 1))
        if item == .taxi {
            slipped = time
            josh.slip()
        }
    }

    private mutating func drop(coins: Int, across: ClosedRange<Double>, from spot: Vec, seed: UInt64) {
        var dice = Dice(seed &* 977)
        let place = josh.place(spot, on: .hips)
        for index in 0..<coins {
            let from = place + Vec(dice.roll(-8...8), dice.roll(-5...5))
            let share = (Double(index) + dice.roll(0.25...0.75)) / Double(coins)
            let start: Double = time + 0.02 + Double(index) * 0.045 + dice.roll(0...0.03)
            let side: Double = dice.roll() > 0.5 ? 1 : -1
            let plan = Fall.Throw(
                x: mix(across.lowerBound, across.upperBound, share), y: dice.roll(712...758),
                up: dice.roll(220...480), spin: dice.roll(-12...12), end: side * dice.roll(1.25...1.55) + 0.3,
                hop: dice.roll(0.32...0.46), slide: dice.roll(-10...16))
            falls.append(Fall(dice.roll() > 0.5 ? .coinA : .coinB, from: from, turned: dice.roll(0...3), at: start, plan))
        }
    }

    private mutating func land(_ fall: Fall) {
        guard let item = Item.allCases.first(where: { $0.kind == fall.kind }), !paid.contains(item) else {
            if coinsDown % 2 == 0, place == .hanging || place == .ending { beats.append(.coin) }
            coinsDown += 1
            return
        }
        let before = owed
        paid.insert(item)
        struckAt[item] = time + 0.06
        guard outcome == .owes else { return }
        count = (before, owed, time)
        knocked = time
        beats.append(.land(item))
        say("Josh paid $\(item.price)", "checkmark", at: time + 0.08, for: 1.7)
        if owed == 0 {
            outcome = .paid
            settledAt = time + 0.75
            title = ("Josh owes you", "Josh paid up", time + 0.75)
        }
    }

    private mutating func settle(_ how: Outcome) {
        guard place == .hanging, outcome == .owes else { return }
        count = (owed, 0, time)
        outcome = how
        beats.append(.done)
        knocked = time
        shaking = nil
        finger = nil
        for (index, item) in Item.allCases.filter({ struckAt[$0] == nil }).enumerated() { struckAt[item] = time + 0.1 + Double(index) * 0.11 }
        settledAt = time + 0.4
        title = ("Josh owes you", how == .paid ? "Josh paid up" : "You let him off", time + 0.3)
        message.until = min(message.until, time)
    }

    /// Blinking, and whistling as if nothing's wrong.
    private mutating func live() {
        if time < shockUntil {
            calmSince = shockUntil
            blinkAt = max(blinkAt, shockUntil + 0.3)
            whistleAt = max(whistleAt, shockUntil + dice.roll(0.5...0.8))
        }
        if time > blinkAt + 0.12 { blinkAt = time + dice.roll(1.8...4.2) }
        if time > whistleAt {
            if outcome != .paid {
                notes.append(time)
                beats.append(.whistle(whistled))
                whistled += 1
            }
            whistleAt = time + dice.roll(0.8...2.2)
            notes.removeAll { time - $0 > 1.1 }
        }
    }

    private mutating func go(_ place: Place) {
        self.place = place
        since = time
    }

    private mutating func say(_ words: String, _ symbol: String, at start: Double, for long: Double) {
        message = (words, symbol, start, start + long)
    }

    /// Off the pocket, out, and back to feel for the taxi.
    private var loose: Double {
        guard let slipped else { return 0 }
        return smooth((time - slipped) / 0.05) * (1 - smooth((time - slipped - 1.35) / 0.55))
    }

    /// What the button's shaking looks like. Harder each time.
    static func path(for item: Item?, at age: Double) -> Vec? {
        let (wide, pace, tall, long) = [(46.0, 2.05, 9.0, 1.5), (56, 2.1, 12, 1.7), (52, 2.0, 24, 2.2)][item?.rawValue ?? 0]
        guard age < long + 0.05 else { return nil }
        let strength = smooth(age / 0.16) * (1 - smooth((age - long + 0.22) / 0.22))
        return Vec(wide * sin(2 * .pi * pace * age), tall * sin(2 * .pi * pace * (item == .taxi ? 1.45 : 2) * age)) * strength
    }

    // MARK: What it looks like

    var frame: Frame {
        var frame = Frame()
        frame.time = time
        frame.fist = josh.fist
        let isIn = place != .home, age = time - since
        frame.owed = owed
        frame.reason = reason
        frame.isSettled = isSettled
        frame.isLetOff = outcome == .letOff

        frame.home = frame.home.indices.map { index in
            let i = Double(index)
            if place == .arriving || place == .hanging { return 1 - clamp((age - 0.015 * i) / 0.14) }
            // "You're owed" and the number are there already when he's been dropped.
            return easeOut((time - homeSince - 0.045 * i) / 0.34)
        }
        frame.bill = frame.bill.indices.map { index in
            switch place {
            case .home: 0
            case .leaving, .ending: 1 - clamp(age / 0.13)
            case .arriving, .hanging: easeOut((age - (isCalm ? 0.2 : 0.58) - 0.045 * Double(index)) / 0.26)
            }
        }
        // His face falls out of the list before the rest of him falls in, and comes back up into it.
        frame.avatar = place == .arriving || place == .hanging ? pow(clamp(age / 0.17), 2) : 1 - easeOut((time - homeSince - 0.16) / 0.3)
        switch place {
        case .home: frame.sumPlace = 0
        case .arriving, .hanging: frame.sumPlace = isCalm ? (age > 0.15 ? 1 : 0) : 1 - pow(1 - clamp((age - 0.04) / 0.5), 4)
        case .ending: frame.sumPlace = 1 - smooth((age - 0.32) / 0.5)
        case .leaving: frame.sumPlace = isCalm ? (age > 0.15 ? 0 : 1) : 1 - smooth((age - 0.12) / 0.42)
        }
        if isCalm, isIn { frame.sumShow = clamp(abs(age - 0.15) / 0.12) }
        if place == .home, homeSince < 1 { frame.sumShow = frame.home[0] }
        frame.sum = Int(mix(Double(count.from), Double(count.to), easeOut((time - count.since) / 0.42)).rounded())
        let hit = time - knocked
        frame.knock = hit < 0.6 && !isCalm ? exp(-hit * 9) * cos(hit * 26) : 0
        frame.struck = Item.allCases.map { item in struckAt[item].map { smooth((time - $0) / 0.24) } ?? 0 }
        frame.title = Self.swap(title.old, title.new, time - title.since)
        frame.settled = settledAt.map { clamp((time - $0) / 0.3) } ?? 0
        frame.goodbye = canLand ? "Let him go" : "Put him back"
        // Over the number, at the top: "Josh paid up" once he's down, and then "You're owed" again.
        if place == .ending, time < homeSince {
            frame.heading = Frame.Words(text: "Josh paid up", show: easeOut((age - 0.85) / 0.25))
        } else {
            frame.heading = landing == nil ? Frame.Words(text: "You're owed", show: frame.home[0]) : Self.swap("Josh paid up", "You're owed", time - homeSince)
        }
        frame.peek = peek
        let shaken = time - thud.at
        frame.thud = shaken < 0.5 && !isCalm ? thud.size * exp(-shaken * 12) * cos(shaken * 46) : 0
        if isIn, place != .leaving || time < message.until + 0.2 {
            let show = min(easeOut((time - message.since) / 0.22), 1 - clamp((time - message.until) / 0.14))
            if show > 0 { frame.message = Frame.Words(text: message.text, symbol: message.symbol, show: show) }
        }
        frame.pieces = shownPieces(fade: place == .leaving ? 1 - clamp(age / 0.16) : isSettled ? 1 : place == .home ? 1 - clamp((time - lent) / 0.2) : 1)
        frame.puffs = shownPuffs
        guard isIn else {
            // Eight times a second is all the list needs, and only while there's something to see.
            frame.time = (time * 8).rounded(.down) / 8
            return frame
        }

        if place == .ending {
            showLanding(&frame)
            return frame
        }
        if isCalm { frame.presence = place == .leaving ? 1 - clamp(age / 0.2) : clamp((age - 0.1) / 0.3) }
        let face = place == .leaving || place == .arriving && !isCalm || time < shockUntil ? "shock" : time > blinkAt && time < blinkAt + 0.12 ? "blink" : "calm"
        frame.shadow = Vec(max(78, mix(96, josh.crown.x - 39, 0.8)), clamp(1 + josh.pull.y / 420))

        let out = Set(falls.map(\.kind)), turn = josh[.hips].turn + Spot.lean
        let isPizzaIn = !out.contains(.pizza) && !paid.contains(.pizza)
        frame.figures = [Frame.Figure(net: .legs, art: isPizzaIn ? "legs-full" : "legs-empty", joints: josh.joints),
                         Frame.Figure(net: .top, art: "top-" + face, joints: josh.joints)]
        frame.pockets = [Item.ticket, .taxi].filter { !out.contains($0.kind) && !paid.contains($0) }
            .map { Frame.Piece(kind: $0.kind, place: josh.place($0.spot, on: .hips), turn: turn + $0.tilt) }
        let mouth = josh.place(Spot.mouth, on: .head)
        frame.notes = notes.compactMap { start in
            let age = time - start, part = age / 1.05
            guard part < 1, place == .hanging else { return nil }
            let across: Double = 14 + 26 * part + sin(age * 7 + start) * 3, up: Double = 6 + 34 * part
            let opacity: Double = min(1, age / 0.08) * (1 - smooth((part - 0.72) / 0.28))
            return Frame.Note(place: mouth + Vec(across, -up), turn: Int(time * 8) % 2 == 0 ? 5 : 11, opacity: opacity, size: 0.8 + 0.2 * easeOut(age / 0.2))
        }
        return frame
    }

    private func shownPieces(fade: Double) -> [Frame.Piece] {
        guard fade > 0 else { return [] }
        var pieces: [(depth: Double, piece: Frame.Piece)] = []
        for fall in falls where time >= fall.start {
            let pose = fall.pose(at: isCalm ? fall.start + 60 : time)
            let isDown = isCalm || time >= fall.lands
            // What's lower down is nearer. What's in the air is in front of everything.
            let depth: Double = pose.place.y + (fall.kind == .taxi ? 12 : 0) + (isDown ? 0 : 900)
            let opacity: Double = fade * (isCalm ? clamp((time - fall.start) / 0.3) : 1)
            pieces.append((depth, Frame.Piece(kind: fall.kind, place: pose.place, turn: pose.turn, squash: pose.squash, opacity: opacity)))
        }
        return pieces.sorted { $0.depth < $1.depth }.map(\.piece)
    }

    private var shownPuffs: [Frame.Puff] {
        (landing?.puffs ?? []).enumerated().compactMap { index, puff in
            let part = (time - puff.start) / 0.62
            guard part > 0, part < 1 else { return nil }
            let out = easeOut(part)
            return Frame.Puff(place: puff.place + puff.drift * out, size: puff.size * (0.45 + 0.75 * out), opacity: 1 - smooth((part - 0.55) / 0.45), turn: Double(index * 67 % 360) + 30 * part)
        }
    }

    private func showLanding(_ frame: inout Frame) {
        let isHandThere = hold != .away
        switch landing?.part {
        case .none, .dropping:
            let tall = landing?.tall ?? 1
            let squash = (pivot: Vec(josh.crown.x, 750), size: Vec(pow(tall, -0.3), tall))
            if josh.isDropped {
                let fallen = josh.fallen
                frame.figures = [Frame.Figure(net: .legs, art: "legs-dropped", joints: fallen, pivot: squash.pivot, size: squash.size),
                                 Frame.Figure(net: .top, art: "top-shock", joints: fallen, pivot: squash.pivot, size: squash.size),
                                 Frame.Figure(net: .legs, art: "hand", joints: josh.hand)]
            } else {
                frame.figures = [Frame.Figure(net: .legs, art: "legs-empty", joints: josh.joints), Frame.Figure(net: .top, art: "top-shock", joints: josh.joints)]
            }
            frame.shadow = Vec(max(78, mix(96, josh.crown.x - 39, 0.8)), 1)
        case .heap:
            guard let landing else { return }
            frame.figures = [Frame.Figure(net: .heap, art: "heap", joints: landing.heap.joints, pivot: landing.pivot, size: landing.size)]
            if isHandThere { frame.figures.append(Frame.Figure(net: .legs, art: "hand", joints: josh.hand)) }
        case .up:
            guard let landing else { return }
            let joints = landing.walker.joints
            frame.figures = [Frame.Figure(net: .up, art: landing.isBlinking(at: time) ? "up-blink" : "up", joints: joints, pivot: landing.pivot, size: landing.size),
                             Frame.Figure(net: .hand, art: "up-hand", joints: joints, pivot: landing.pivot, size: landing.size)]
            let foot = joints[0].root
            frame.shadow = Vec(foot.x + 12, clamp(1 - (742 - foot.y) / 110) * 0.8)
        case .gone: break
        }
    }

    /// The old words go, then the new ones come: never both at once.
    private static func swap(_ old: String, _ new: String, _ age: Double) -> Frame.Words {
        if age < 0 { return Frame.Words(text: old, show: 1) }
        if age < 0.1, !old.isEmpty { return Frame.Words(text: old, show: 1 - age / 0.1) }
        return Frame.Words(text: new, show: easeOut((age - 0.1) / 0.2))
    }
}
