import SwiftUI

/// What Josh owes, beside him, and the big number that slides over from the list.
struct BillView: View {
    let frame: Frame, fit: Fit

    var body: some View {
        ZStack(alignment: .topLeading) {
            if frame.shadow.y > 0.02, frame.presence > 0 {
                ShadowScribble(share: frame.shadow.y, beat: Int(frame.time * 8))
                    .inked(fit(5.5 * min(1, frame.shadow.y * 1.4)))
                    .frame(width: fit(130), height: fit(15))
                    .opacity(frame.presence)
                    .at(frame.shadow.x - 65, 737.5, fit)
            }
            Words(text: frame.title.text, size: fit(19), height: fit(20))
                .opacity(frame.bill[0] * frame.title.show)
                .at(192, 503 + (1 - frame.bill[0]) * 10 + (1 - frame.title.show) * 3, fit)
            ForEach(Item.allCases) { item in
                let show = frame.bill[1 + item.rawValue]
                row(item)
                    .opacity(show)
                    .at(192, 618 + Double(item.rawValue) * 24 + (1 - show) * 10, fit)
            }
            Words(text: "$\(frame.sum)", size: fit(86), height: fit(72))
                .kerning(fit(-2.5))
                .scaleEffect(x: 1 + frame.knock * 0.05, y: 1 - frame.knock * 0.13, anchor: .bottomLeading)
                .opacity(frame.sumShow)
                .at(mix(17, 189, frame.sumPlace), mix(110, 529, frame.sumPlace) + frame.knock * 7, fit)
        }
        .frame(width: fit.size.width, height: fit.size.height, alignment: .topLeading)
    }

    private func row(_ item: Item) -> some View {
        let struck = frame.struck[item.rawValue]
        return ZStack(alignment: .topLeading) {
            Words(text: item.name, size: fit(17), height: fit(24))
            Words(text: "\(item.price)", size: fit(17), height: fit(24))
                .frame(width: fit(178), alignment: .trailing)
            if struck > 0 {
                Scribble(kind: item.rawValue)
                    .trim(from: 0, to: struck)
                    .inked(fit(2.7))
                    .frame(width: fit(188), height: fit(25))
                    .offset(x: fit(-5))
            }
        }
        .frame(width: fit(178), height: fit(24), alignment: .topLeading)
    }
}

/// What he's whistling, the dust he makes, and what the app has to say.
struct SayingsView: View {
    let frame: Frame, fit: Fit

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(frame.notes.enumerated()), id: \.offset) { _, note in
                NoteMark(scale: fit.scale)
                    .rotationEffect(.degrees(note.turn))
                    .scaleEffect(note.size)
                    .opacity(note.opacity)
                    .at(note.place.x - 11, note.place.y - 13, fit)
            }
            ForEach(Array(frame.puffs.enumerated()), id: \.offset) { _, puff in
                let wide = fit(puff.size * 2), isSmall = puff.size < 15
                ZStack {
                    Cloud().fill(Paint.page)
                    Cloud().inked(fit(isSmall ? 1.7 : 2.4))
                    if !isSmall { Curl().inked(fit(1.8)) }
                }
                .frame(width: wide, height: wide)
                .rotationEffect(.degrees(puff.turn))
                .opacity(puff.opacity)
                .at(puff.place.x - puff.size, puff.place.y - puff.size, fit)
            }
            if frame.message.show > 0 {
                HStack(spacing: fit(7)) {
                    Image(systemName: frame.message.symbol)
                        .font(.system(size: fit(12), weight: .bold))
                    Words(text: frame.message.text, size: fit(14.5), height: fit(38), color: Paint.page)
                }
                .foregroundStyle(Paint.page)
                .padding(.leading, fit(14))
                .padding(.trailing, fit(16))
                .background(Paint.ink, in: Capsule())
                .fixedSize()
                .frame(width: fit(361), alignment: .trailing)
                .opacity(frame.message.show)
                .at(16, 113 + (frame.message.show - 1) * 8, fit)
            }
        }
        .frame(width: fit.size.width, height: fit.size.height, alignment: .topLeading)
    }
}
