import SwiftUI

@main
struct SerialToolApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 800, minHeight: 500)
        }
        .defaultSize(width: 920, height: 560)
        .windowResizability(.contentMinSize)
    }
}
