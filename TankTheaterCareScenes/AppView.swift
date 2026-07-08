import SwiftUI

struct AppView: View {
    @EnvironmentObject private var store: CareSceneStore
    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem { Label("Scenes", systemImage: "fish") }
                .tag(0)
            SettingsPrivacyView()
                .tabItem { Label("Privacy", systemImage: "hand.raised") }
                .tag(1)
        }
        .tint(.teal)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.consumePendingShortcutDraft() }
        }
    }
}
