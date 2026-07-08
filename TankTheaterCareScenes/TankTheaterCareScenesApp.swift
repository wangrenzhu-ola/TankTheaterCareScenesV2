import SwiftUI

@main
struct TankTheaterCareScenesApp: App {
    @StateObject private var store = CareSceneStore()
    @StateObject private var premium = PremiumStore()

    var body: some Scene {
        WindowGroup {
            AppView()
                .environmentObject(store)
                .environmentObject(premium)
                .task { await premium.loadProducts() }
        }
    }
}
