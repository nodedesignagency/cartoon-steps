import SwiftUI

/// Everyone who's borrowed money, and the only one who hasn't paid.
struct Friend: Identifiable {
    /// Josh's reason is whatever he hasn't paid for yet, so it isn't here.
    let name: String, reason: String, color: Color
    var id: String { name }

    static let all = [
        Friend(name: "Josh", reason: "", color: Paint.yellow),
        Friend(name: "Mia", reason: "Concert tickets", color: Paint.mint),
        Friend(name: "Sam", reason: "Ramen, twice", color: Paint.coral),
        Friend(name: "Theo", reason: "The deposit", color: Paint.blue),
    ]
}

/// The list. The big number isn't here: it belongs to both screens.
struct HomeView: View {
    let frame: Frame, fit: Fit

    static let firstRow = 214.0, rowHeight = 88.0

    var body: some View {
        ZStack(alignment: .topLeading) {
            Words(text: frame.heading.text, size: fit(20), height: fit(24))
                .opacity(frame.heading.show)
                .at(20, 82, fit)
            ForEach(Array(Friend.all.enumerated()), id: \.element.id) { index, friend in
                let show = frame.home[1 + index]
                row(friend, isJosh: index == 0)
                    .frame(width: fit(353), height: fit(Self.rowHeight), alignment: .topLeading)
                    .opacity(show)
                    .at(20, Self.firstRow + Double(index) * Self.rowHeight + (1 - show) * 10, fit)
            }
            InkLine().inked(fit(2))
                .frame(width: fit(353), height: fit(4))
                .opacity(frame.home[5])
                .at(20, Self.firstRow + 4 * Self.rowHeight - 2, fit)
            // On the ground: who's left, or what he left.
            if !frame.isSettled {
                Words(text: "Everyone's paid but Josh", size: fit(24.5), height: fit(30))
                    .frame(width: fit(Frame.width))
                    .opacity(frame.home[5])
                    .at(0, 718 + (1 - frame.home[5]) * 8, fit)
            } else if frame.pieces.isEmpty {
                Words(text: "Nobody owes you a thing", size: fit(23), height: fit(28))
                    .frame(width: fit(Frame.width))
                    .opacity(frame.home[5])
                    .at(0, 718, fit)
            }
        }
        .frame(width: fit.size.width, height: fit.size.height, alignment: .topLeading)
    }

    private func row(_ friend: Friend, isJosh: Bool) -> some View {
        let isOpen = isJosh && !frame.isSettled
        return ZStack(alignment: .topLeading) {
            InkLine().inked(fit(2))
                .frame(width: fit(353), height: fit(4))
                .offset(y: fit(-2))
            face(friend, isJosh: isJosh)
                .frame(width: fit(54), height: fit(54))
                .offset(y: fit(17))
            Words(text: friend.name, size: fit(21), height: fit(26))
                .offset(x: fit(68), y: fit(19))
            Words(text: isJosh ? frame.reason : friend.reason, size: fit(14), height: fit(20))
                .opacity(0.6)
                .offset(x: fit(68), y: fit(46))
            HStack(spacing: fit(15)) {
                if isOpen {
                    Words(text: "$\(frame.owed)", size: fit(24), height: fit(28))
                    Chevron(isBack: false).inked(fit(2.6)).frame(width: fit(6), height: fit(13))
                } else {
                    Words(text: isJosh && frame.isLetOff ? "Let off" : "Settled up", size: fit(15), height: fit(20)).opacity(0.5)
                }
            }
            .frame(width: fit(isOpen ? 350 : 353), height: fit(Self.rowHeight), alignment: .trailing)
        }
    }

    @ViewBuilder
    private func face(_ friend: Friend, isJosh: Bool) -> some View {
        ZStack {
            InkBox(fill: friend.color, line: fit(2.4))
            if isJosh {
                Image("josh-face")
                    .resizable()
                    .frame(width: fit(56), height: fit(56))
                    // He drops out of the bottom, and a moment later out of the top of the screen.
                    .offset(y: fit(frame.avatar * 58))
                    .frame(width: fit(50), height: fit(50))
                    .clipShape(Circle())
                InkPill().inked(fit(2.4))
            } else {
                Words(text: String(friend.name.prefix(1)), size: fit(24), height: fit(54))
            }
        }
    }
}

/// Josh, hiding behind the ground to see if you've noticed. He's drawn under the ground, and his fingers over it.
struct PeekView: View {
    let peek: Frame.Peek, fit: Fit

    var body: some View {
        ZStack(alignment: .topLeading) {
            if peek.lift > 0.005 {
                // Both are there all the time, so a blink doesn't have to load anything.
                ForEach(["peek", "peek-blink"], id: \.self) { name in
                    Image(name)
                        .resizable()
                        .frame(width: fit(80.7), height: fit(168))
                        .opacity((name == "peek-blink") == peek.isBlinking ? 1 : 0)
                        .at(peek.x - 41, 691 - peek.lift * 124, fit)
                }
            }
        }
        .frame(width: fit.size.width, height: fit.size.height, alignment: .topLeading)
    }
}

struct FingersView: View {
    let peek: Frame.Peek, fit: Fit

    var body: some View {
        // They come over the edge after his hair, and go before it.
        let show = clamp(peek.lift * 1.6 - 0.45)
        ZStack(alignment: .topLeading) {
            if show > 0 {
                ForEach([-60.0, 60], id: \.self) { side in
                    Image("fingers")
                        .resizable()
                        .frame(width: fit(44), height: fit(22))
                        // Drawn pointing up: over the edge they point down.
                        .scaleEffect(x: 1, y: -show, anchor: .top)
                        .at(peek.x + side - 22, 689 + 22 * show, fit)
                }
            }
        }
        .frame(width: fit.size.width, height: fit.size.height, alignment: .topLeading)
    }
}
