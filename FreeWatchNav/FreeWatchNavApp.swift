import SwiftUI

@main
struct FreeWatchNavApp: App {
    @StateObject private var navManager = NavigationManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(navManager)
                .onAppear {
                    navManager.requestPermissions()
                }
                .onOpenURL { url in
                    navManager.handleIncomingURL(url)
                }
        }
    }
}
