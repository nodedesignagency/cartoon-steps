import SwiftUI

/// Sets the drawing, 393 by 852, on the phone it's on, so that the arm comes out of the Dynamic Island.
struct Fit: Equatable {
    var size: CGSize
    var scale: CGFloat
    /// Where the drawing's top left corner goes.
    var x: CGFloat, y: CGFloat
    /// How far down the drawing the arm is hidden: to the middle of the island, or not at all without one.
    var cover: CGFloat

    /// `top` is the screen's inset. Phones with an island have more than 51, and the island starts 48 above the inset's end.
    init(size: CGSize, top: CGFloat) {
        let hasIsland = top > 51
        self.size = size
        scale = min(size.width / Frame.width, size.height / Frame.height)
        x = (size.width - Frame.width * scale) / 2
        y = hasIsland ? top - 48 - 11 * scale : max(0, top - 47 * scale)
        cover = hasIsland ? 30 : -200
    }

    func callAsFunction(_ length: Double) -> CGFloat { length * scale }
}

extension View {
    /// Puts the view's top left corner at a place in the drawing. For things in a `ZStack(alignment: .topLeading)`.
    func at(_ x: Double, _ y: Double, _ fit: Fit) -> some View {
        offset(x: fit.x + fit(x), y: fit.y + fit(y))
    }
}
