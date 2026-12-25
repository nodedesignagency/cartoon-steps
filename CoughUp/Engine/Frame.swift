import Foundation

/// Everything there is to draw at one moment. The engine decides it all; the views and the preview only draw it.
struct Frame: Equatable, Codable {
    static let width = 393.0, height = 852.0

    enum Face: String, Codable { case calm, blink, shock }

    struct Piece: Equatable, Codable {
        var kind: Fall.Kind, place: Vec, turn: Double, squash = 0.0, opacity = 1.0
    }

    /// Words that are there, on their way in, or on their way out.
    struct Words: Equatable, Codable {
        var text = "", symbol = "", show = 0.0
    }

    struct Note: Equatable, Codable {
        var place: Vec, turn: Double, opacity: Double, size: Double
    }

    var time = 0.0

    // Josh
    var joints: [Josh.Joint] = []
    var face = Face.calm
    var isPizzaIn = true
    /// Behind him, in his pockets.
    var pockets: [Piece] = []
    /// In front of him, or on the ground, in the order they're drawn.
    var pieces: [Piece] = []
    var notes: [Note] = []
    var fist = Vec(0, 0), shadow = Vec(0, 0)
    /// How much of him there is: only less than 1 with Reduce Motion.
    var presence = 1.0

    // The two screens
    /// How far in each part of the list is, and each part of Josh's bill.
    var home = [Double](repeating: 0, count: 6), bill = [Double](repeating: 0, count: 8)
    /// His face in the list: 1 is fallen out of it.
    var avatar = 0.0
    /// What he still owes, and how it ended.
    var owed = 0, reason = "", isSettled = false, isLetOff = false
    var sum = 0, knock = 0.0, sumShow = 1.0
    /// The number goes from the top of the list, 0, to its place beside him, 1.
    var sumPlace = 0.0
    var struck = [Double](repeating: 0, count: Item.allCases.count)
    var title = Words(), message = Words()
    /// The buttons: 0 is "Let him off" and "Shake him", 1 is "Let him go".
    var settled = 0.0
}
