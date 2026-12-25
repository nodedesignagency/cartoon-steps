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

/// The heap he lands in, and Josh the right way up. Each stick turns on the end of another.
struct Stick {
    let name: String, parent: Int
    let from: Vec, to: Vec

    init(_ name: String, on parent: Int, from: Vec, to: Vec) {
        self.name = name
        self.parent = parent
        self.from = from
        self.to = to
    }

    static let heap: [Stick] = [
        Stick("body", on: -1, from: Vec(191.024, 748.993), to: Vec(183.762, 592.865)),
        Stick("legL", on: 0, from: Vec(149.268, 585.603), to: Vec(112.959, 661.852)),
        Stick("kneeL", on: 1, from: Vec(112.959, 665.483), to: Vec(100.977, 554.740)),
        Stick("shinL", on: 2, from: Vec(100.251, 552.925), to: Vec(69.388, 611.019)),
        Stick("footL", on: 3, from: Vec(66.121, 616.465), to: Vec(31.264, 680.006)),
        Stick("legR", on: 0, from: Vec(229.148, 585.603), to: Vec(285.427, 674.560)),
        Stick("kneeR", on: 5, from: Vec(287.242, 676.375), to: Vec(303.582, 567.448)),
        Stick("shinR", on: 6, from: Vec(305.397, 567.448), to: Vec(326.093, 647.328)),
        Stick("footR", on: 7, from: Vec(328.272, 652.774), to: Vec(363.491, 683.637)),
        Stick("head", on: 0, from: Vec(140.191, 723.577), to: Vec(71.204, 736.285)),
        Stick("hair", on: 9, from: Vec(67.573, 719.946), to: Vec(20.371, 745.362)),
        Stick("arm", on: 0, from: Vec(198.285, 736.285), to: Vec(314.474, 736.285)),
        Stick("palm", on: 11, from: Vec(318.105, 734.470), to: Vec(370.753, 732.654)),
    ]

    static let upright: [Stick] = [
        Stick("foot", on: -1, from: Vec(204.000, 742.000), to: Vec(205.250, 692.000)),
        Stick("shin", on: 0, from: Vec(205.250, 690.750), to: Vec(204.000, 602.000)),
        Stick("thigh", on: 1, from: Vec(204.000, 599.500), to: Vec(214.000, 502.000)),
        Stick("back", on: 2, from: Vec(229.500, 497.000), to: Vec(227.750, 317.000)),
        Stick("head", on: 3, from: Vec(227.500, 304.500), to: Vec(227.500, 217.000)),
        Stick("hair", on: 4, from: Vec(227.500, 209.500), to: Vec(223.250, 132.000)),
        Stick("upperL", on: 3, from: Vec(181.250, 339.250), to: Vec(157.000, 418.250)),
        Stick("foreL", on: 6, from: Vec(157.000, 419.500), to: Vec(139.750, 492.000)),
        Stick("handL", on: 7, from: Vec(139.250, 493.750), to: Vec(133.500, 547.000)),
        Stick("upperR", on: 3, from: Vec(279.000, 339.250), to: Vec(331.000, 405.750)),
        Stick("foreR", on: 9, from: Vec(331.500, 407.250), to: Vec(276.500, 402.000)),
        Stick("handR", on: 10, from: Vec(272.000, 401.500), to: Vec(219.000, 392.000)),
        Stick("thigh2", on: 2, from: Vec(266.500, 518.500), to: Vec(278.500, 612.000)),
        Stick("shin2", on: 12, from: Vec(280.250, 614.500), to: Vec(332.750, 554.500)),
        Stick("foot2", on: 13, from: Vec(335.250, 549.500), to: Vec(366.500, 577.000)),
    ]
}
