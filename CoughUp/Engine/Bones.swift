// Written by tools/art/export.py. Don't edit it here.

/// Josh's bones as he was drawn, in the phone's points: 393 by 852, y down.
enum Limb: Int, CaseIterable, Codable {
    case arm, fist, shin, thigh, hips, belly, chest, head, hair, thigh2, shin2, foot, upperL, foreL, handL, upperR, foreR, handR
}

struct Bone {
    let limb: Limb, parent: Limb?
    /// Where it turns, and where it ends.
    let from: Vec, to: Vec
    let length: Double, along: Vec

    init(_ limb: Limb, on parent: Limb?, from: Vec, to: Vec) {
        self.limb = limb
        self.parent = parent
        self.from = from
        self.to = to
        length = (to - from).length
        along = (to - from) / length
    }
}

let bones: [Bone] = [
    Bone(.arm, on: nil, from: Vec(173.557, -53.094), to: Vec(159.865, 71.909)),
    Bone(.fist, on: .arm, from: Vec(159.865, 71.909), to: Vec(141.698, 137.829)),
    Bone(.shin, on: .fist, from: Vec(141.459, 140.564), to: Vec(135.000, 236.440)),
    Bone(.thigh, on: .shin, from: Vec(134.880, 237.808), to: Vec(139.769, 301.612)),
    Bone(.hips, on: .thigh, from: Vec(142.504, 301.851), to: Vec(147.221, 373.906)),
    Bone(.belly, on: .hips, from: Vec(145.888, 376.545), to: Vec(141.941, 421.665)),
    Bone(.chest, on: .belly, from: Vec(141.821, 423.032), to: Vec(136.695, 494.227)),
    Bone(.head, on: .chest, from: Vec(137.105, 505.284), to: Vec(134.970, 608.428)),
    Bone(.hair, on: .head, from: Vec(134.064, 612.482), to: Vec(126.613, 672.451)),
    Bone(.thigh2, on: .hips, from: Vec(184.821, 322.086), to: Vec(241.818, 237.519)),
    Bone(.shin2, on: .thigh2, from: Vec(244.673, 236.391), to: Vec(277.505, 317.795)),
    Bone(.foot, on: .shin2, from: Vec(279.881, 322.136), to: Vec(332.726, 332.271)),
    Bone(.upperL, on: .chest, from: Vec(98.411, 490.877), to: Vec(79.595, 570.518)),
    Bone(.foreL, on: .upperL, from: Vec(78.928, 571.837), to: Vec(75.733, 655.600)),
    Bone(.handL, on: .foreL, from: Vec(75.494, 658.335), to: Vec(71.239, 722.716)),
    Bone(.upperR, on: .chest, from: Vec(181.883, 481.647), to: Vec(249.973, 443.516)),
    Bone(.foreR, on: .upperR, from: Vec(251.460, 442.269), to: Vec(225.498, 386.265)),
    Bone(.handR, on: .foreR, from: Vec(224.097, 383.387), to: Vec(204.783, 345.876)),
]

/// Where things sit on him before he's touched.
enum Spot {
    static let ticket = Vec(88.634, 363.269)
    static let pizza = Vec(106.126, 347.578)
    static let taxi = Vec(219.315, 345.200)
    static let mouth = Vec(150.792, 547.263)
    /// How far he leans as he was drawn, against the pictures.
    static let lean = 0.08727
}
