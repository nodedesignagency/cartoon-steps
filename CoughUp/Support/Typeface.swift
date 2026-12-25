import CoreText
import SwiftUI

/// Gasoek One, under the SIL Open Font License.
enum Typeface {
    static let name = "GasoekOne-Regular"

    static func register() {
        guard let url = Bundle.main.url(forResource: "GasoekOne", withExtension: "ttf") else {
            assertionFailure("GasoekOne.ttf isn't in the app")
            return
        }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

extension Font {
    static func fat(_ size: CGFloat) -> Font { .custom(Typeface.name, fixedSize: size) }
}
