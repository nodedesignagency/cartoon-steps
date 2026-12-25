import Foundation

/// Everything there is to draw at one moment. The engine decides it all; the views and the preview only draw it.
struct Frame: Equatable, Codable {
    static let width = 393.0, height = 852.0

    /// One drawing of Josh, or half of one: its net, its picture, where its bones are, and how it's squashed, towards what.
    struct Figure: Equatable, Codable {
        enum Net: String, Codable, CaseIterable { case legs, top, heap, up, hand = "up-hand" }

        var net: Net, art: String, joints: [Joint]
        var pivot = Vec(0, 0), size = Vec(1, 1)
    }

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

    struct Puff: Equatable, Codable {
        var place: Vec, size: Double, opacity: Double, turn: Double
    }

    /// Josh hiding behind the ground, looking at the list.
    struct Peek: Equatable, Codable {
        var x = 300.0, lift = 0.0, isBlinking = false
    }

    var time = 0.0

    // Josh
    /// Behind him, in his pockets.
    var pockets: [Piece] = []
    var figures: [Figure] = []
    /// In front of him, or on the ground, in the order they're drawn.
    var pieces: [Piece] = []
    var notes: [Note] = [], puffs: [Puff] = []
    var fist = Vec(0, 0), shadow = Vec(0, 0)
    /// How much of him there is: only less than 1 with Reduce Motion.
    var presence = 1.0
    /// How far the whole screen's been knocked down.
    var thud = 0.0

    // The two screens
    /// How far in each part of the list is, and each part of Josh's bill.
    var home = [Double](repeating: 0, count: 6), bill = [Double](repeating: 0, count: 8)
    /// His face in the list: 1 is fallen out of it.
    var avatar = 0.0, peek = Peek()
    /// What he still owes, and how it ended.
    var owed = 0, reason = "", isSettled = false, isLetOff = false
    var sum = 0, knock = 0.0, sumShow = 1.0
    /// The number goes from the top of the list, 0, to its place beside him, 1.
    var sumPlace = 0.0
    var struck = [Double](repeating: 0, count: Item.allCases.count)
    var title = Words(), heading = Words(), message = Words()
    /// The buttons: 0 is "Let him off" and "Shake him", 1 is the last one, and what it says.
    var settled = 0.0, goodbye = ""
}
