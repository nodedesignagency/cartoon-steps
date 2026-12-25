import SwiftUI

/// Everything here is drawn with the same brush as Josh: nothing's quite straight, and no two sides match.
/// tools/preview/preview.html draws the same: change both.

/// A pill, or with equal sides, a circle.
struct InkPill: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height, r = min(h * 0.48, w / 2)
        var path = Path()
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x, y: rect.minY + y) }
        path.move(to: point(r, 1))
        path.addCurve(to: point(w - r, 0.5), control1: point(w * 0.33, -0.8), control2: point(w * 0.7, 0.7))
        path.addCurve(to: point(w - 0.6, h * 0.5), control1: point(w - r * 0.36, 0.6), control2: point(w - 0.2, h * 0.2))
        path.addCurve(to: point(w - r, h - 0.6), control1: point(w - 1, h * 0.82), control2: point(w - r * 0.4, h - 0.8))
        path.addCurve(to: point(r, h - 1.2), control1: point(w * 0.68, h + 0.7), control2: point(w * 0.3, h - 0.4))
        path.addCurve(to: point(0.8, h * 0.5), control1: point(r * 0.36, h - 1.2), control2: point(0.4, h * 0.8))
        path.addCurve(to: point(r, 1), control1: point(1.2, h * 0.18), control2: point(r * 0.4, 1.2))
        path.closeSubpath()
        return path
    }
}

/// The line between two rows.
struct InkLine: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        var path = Path()
        path.move(to: CGPoint(x: 0, y: 2.2))
        path.addCurve(to: CGPoint(x: w * 0.52, y: 1.9), control1: CGPoint(x: w * 0.2, y: 0.8), control2: CGPoint(x: w * 0.36, y: 3))
        path.addCurve(to: CGPoint(x: w, y: 2.3), control1: CGPoint(x: w * 0.68, y: 0.8), control2: CGPoint(x: w * 0.84, y: 1))
        return path
    }
}

/// What's paid, scribbled out: never the same twice.
struct Scribble: Shape {
    let kind: Int

    private static let lines: [[(Double, Double)]] = [
        [(1, 15.5), (30, 11), (88, 13.5), (143, 9.5), (104, 14.5), (62, 13.5), (22, 18.5)],
        [(0, 11), (40, 15), (92, 10), (144, 13.5), (100, 10), (48, 17), (8, 14.5)],
        [(2, 14), (36, 9.5), (84, 15.5), (143, 11), (98, 16), (70, 11.5), (30, 17.5)],
    ]

    func path(in rect: CGRect) -> Path {
        let p = Self.lines[kind % Self.lines.count].map { CGPoint(x: rect.width * $0.0 / 144, y: rect.height * $0.1 / 25) }
        var path = Path()
        path.move(to: p[0])
        path.addCurve(to: p[3], control1: p[1], control2: p[2])
        path.addCurve(to: p[6], control1: p[4], control2: p[5])
        return path
    }
}

/// His shadow, scribbled side to side round the middle of the rectangle.
struct ShadowScribble: Shape {
    /// How big it is, and which of three times it's been drawn.
    let share: Double, beat: Int

    func path(in rect: CGRect) -> Path {
        let shake = [0.3, -0.5, 0.8, -0.2, 0.6, -0.7, 0.1, 0.5], strokes = 15
        let wide = Double(rect.width) * share, tall = Double(rect.height) * share, unit = Double(rect.width) / 130
        var path = Path()
        for index in 0...strokes {
            let along = (Double(index) / Double(strokes) * 2 - 1) * 0.95, round = max(0, 1 - along * along).squareRoot()
            let x = Double(rect.midX) + along * wide / 2, off = shake[(index + beat % 3 * 3) % 8] * 1.6 * unit
            let low = CGPoint(x: x - 4 * unit + off, y: Double(rect.midY) + round * tall / 2 + off * 0.4)
            let high = CGPoint(x: x + 5 * unit + off, y: Double(rect.midY) - round * tall / 2 - off * 0.3)
            if index == 0 { path.move(to: low) } else { path.addLine(to: low) }
            path.addLine(to: high)
        }
        return path
    }
}

/// What he's whistling, 22 by 26.
struct NoteMark: View {
    let scale: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            Stem().stroke(Paint.ink, style: StrokeStyle(lineWidth: 2.4 * scale, lineCap: .round, lineJoin: .round))
            Ellipse().fill(Paint.ink)
                .frame(width: 8.4 * scale, height: 6.2 * scale)
                .rotationEffect(.degrees(-18))
                .offset(x: 1.8 * scale, y: 17.4 * scale)
        }
        .frame(width: 22 * scale, height: 26 * scale, alignment: .topLeading)
    }

    private struct Stem: Shape {
        func path(in rect: CGRect) -> Path {
            let s = rect.width / 22
            var path = Path()
            path.move(to: CGPoint(x: 9 * s, y: 20.5 * s))
            path.addLine(to: CGPoint(x: 9 * s, y: 3.5 * s))
            path.addCurve(to: CGPoint(x: 17 * s, y: 12 * s), control1: CGPoint(x: 11 * s, y: 7.5 * s), control2: CGPoint(x: 16 * s, y: 7.5 * s))
            return path
        }
    }
}

/// A puff of dust. The points are a cloud 68 across, round its middle.
struct Cloud: Shape {
    func path(in rect: CGRect) -> Path {
        let p = dots([(-30, 10), (-44, 8), (-44, -10), (-30, -12), (-30, -26), (-12, -32), (-4, -22), (6, -34), (26, -28), (24, -14),
                      (40, -14), (42, 6), (28, 9), (24, 20), (8, 22), (2, 14), (-6, 24), (-26, 22), (-30, 10)], in: rect)
        var path = Path()
        path.move(to: p[0])
        for index in stride(from: 1, to: p.count, by: 3) { path.addCurve(to: p[index + 2], control1: p[index], control2: p[index + 1]) }
        path.closeSubpath()
        return path
    }
}

struct Curl: Shape {
    func path(in rect: CGRect) -> Path {
        let p = dots([(-14, -6), (-6, -14), (6, -10), (4, -2), (8, 4), (16, 0), (20, -4), (17, -9), (-20, 4), (-14, 8), (-8, 6), (-8, 1)], in: rect)
        var path = Path()
        for index in stride(from: 0, to: p.count, by: 4) {
            path.move(to: p[index])
            path.addCurve(to: p[index + 3], control1: p[index + 1], control2: p[index + 2])
        }
        return path
    }
}

private func dots(_ points: [(Double, Double)], in rect: CGRect) -> [CGPoint] {
    points.map { CGPoint(x: rect.midX + $0.0 * rect.width / 68, y: rect.midY + $0.1 * rect.width / 68) }
}

struct Chevron: Shape {
    var isBack = true

    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height, near = isBack ? w : 0, far = isBack ? 0 : w
        var path = Path()
        path.move(to: CGPoint(x: near, y: 0))
        path.addLine(to: CGPoint(x: far, y: h * 0.5))
        path.addLine(to: CGPoint(x: isBack ? w * 1.04 : w * 0.05, y: h))
        return path
    }
}

extension Shape {
    func inked(_ width: CGFloat) -> some View {
        stroke(Paint.ink, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
}

/// A pill filled with `fill`, with an ink edge.
struct InkBox: View {
    let fill: Color
    var line: CGFloat = 2.4

    var body: some View {
        ZStack {
            InkPill().fill(fill)
            InkPill().inked(line)
        }
    }
}

/// Words on one line, in the middle of a height, whatever the font thinks its lines need.
struct Words: View {
    let text: String, size: CGFloat, height: CGFloat
    var color = Paint.ink

    var body: some View {
        Text(verbatim: text)
            .font(.fat(size))
            .foregroundStyle(color)
            .fixedSize()
            .frame(height: height)
    }
}

struct Pressed: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

/// A row of the list goes grey under the finger.
struct PressedRow: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(Paint.ink.opacity(configuration.isPressed ? 0.06 : 0))
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
