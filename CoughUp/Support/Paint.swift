import SwiftUI

enum Paint {
    static let ink = Color(hex: 0x17151A)
    static let page = Color(hex: 0xF5F4F1)
    static let ground = Color(hex: 0xF4AABA)
    static let yellow = Color(hex: 0xF7CB54)
    static let mint = Color(hex: 0x9ED9C0)
    static let coral = Color(hex: 0xF08A70)
    static let blue = Color(hex: 0x9DBDF0)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}
