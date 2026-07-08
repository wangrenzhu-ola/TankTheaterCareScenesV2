import SwiftUI

struct SettingsPrivacyView: View {
    @EnvironmentObject private var store: CareSceneStore
    @EnvironmentObject private var premium: PremiumStore
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Privacy") {
                    Toggle("Allow optional AI routing after review", isOn: $store.privacyChoice.optionalAIRoutingAllowed)
                    Toggle("Allow local export previews", isOn: $store.privacyChoice.localExportAllowed)
                    NavigationLink("Read Privacy / AI boundary") { PrivacyBoundaryView() }
                }
                Section("Premium boundary") {
                    LabeledContent("Premium unlocked", value: premium.isPremiumUnlocked ? "Yes" : "No")
                    Text("The first one-tank Care Scene loop is never paywalled. Premium only adds multiple tanks, longer history, export, and themes.")
                }
                Section("Local data") {
                    Button("Delete local Care Scene data", role: .destructive) { confirmDelete = true }
                }
            }
            .navigationTitle("Privacy")
            .alert("Delete local Care Scene data?", isPresented: $confirmDelete) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) { store.clearAllLocalData() }
            } message: { Text("This removes saved Care Scenes, drafts, and privacy choices from this device only.") }
        }
    }
}

struct PrivacyBoundaryView: View {
    var body: some View {
        List {
            Section("On-device storage") {
                Text("Care Scenes, readings, observations, drafts, premium state, and privacy choices stay on device unless you export them.")
            }
            Section("Optional AI boundary") {
                Text("Manual rules fully deliver v2. Optional note cleanup is Kimi-ready for a future user-approved route, but this app contains no API keys and never saves AI text automatically.")
            }
            Section("Review notes") {
                Text("TankTheater does not claim live sensors, veterinary diagnosis, emergency care, community data, or autonomous aquarium decisions.")
            }
        }
        .navigationTitle("Privacy / AI")
    }
}
