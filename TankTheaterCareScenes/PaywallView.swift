import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject private var premium: PremiumStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Premium Tank Theater").font(.largeTitle.bold())
                Text("Unlock multiple tanks, longer local history, export, and extra stage themes. Your first core Care Scene remains free.")
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(["Multiple tank stages", "Longer cue history", "Local export", "Extra stage themes"], id: \.self) { feature in
                        Label(feature, systemImage: "sparkles")
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.teal.opacity(0.10), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
                Button("Unlock Premium") { Task { await premium.purchasePremium() } }
                    .buttonStyle(.borderedProminent)
                    .accessibilityLabel("Unlock Premium with StoreKit")
                Button("Restore Purchases") { Task { await premium.restorePurchases() } }
                    .buttonStyle(.bordered)
                Text(premium.message).font(.footnote).foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle("Premium")
    }
}
