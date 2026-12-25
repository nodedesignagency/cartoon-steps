import SwiftUI

@main
struct CoughUpApp: App {
    init() {
        Typeface.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
