import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: CareSceneStore
    @EnvironmentObject private var premium: PremiumStore
    @State private var path: [Route] = []

    enum Route: Hashable {
        case studio
        case detail(CareSceneRecord.ID)
        case paywall
        case privacy
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HeaderCard(openPaywall: { path.append(.paywall) })
                    if let record = store.latestRecord {
                        LatestSceneCard(record: record, open: { path.append(.detail(record.id)) })
                        recentScenes
                    } else {
                        EmptyCareSceneCard(start: startNewScene, privacy: { path.append(.privacy) })
                    }
                    PremiumTeaser(isUnlocked: premium.isPremiumUnlocked, open: { path.append(.paywall) })
                }
                .padding()
            }
            .navigationTitle("TankTheater")
            .toolbar { Button("New Care Scene", action: startNewScene).accessibilityLabel("Start your first Care Scene") }
            .overlay(alignment: .bottom) { if let banner = store.banner { ToastBanner(text: banner) } }
            .navigationDestination(for: Route.self, destination: destination)
        }
    }

    private var recentScenes: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recent Care Scenes").font(.headline)
            ForEach(PremiumPolicy.visibleHistory(store.records, premium: premium.isPremiumUnlocked)) { record in
                Button { path.append(.detail(record.id)) } label: {
                    HStack {
                        CueBadge(cue: record.cue)
                        VStack(alignment: .leading) {
                            Text(record.draft.title).font(.headline)
                            Text(record.changedFromPrevious).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding()
                    .background(.background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            if !premium.isPremiumUnlocked && store.records.count > PremiumPolicy.freeHistoryLimit {
                Button { path.append(.paywall) } label: {
                    Label("Premium locked: unlock longer Care Scene history", systemImage: "lock.fill")
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .studio:
            CareSceneStudioView(mode: .create)
        case .detail(let id):
            CareSceneDetailView(recordID: id)
        case .paywall:
            PaywallView()
        case .privacy:
            PrivacyBoundaryView()
        }
    }

    private func startNewScene() {
        store.beginNewScene()
        path.append(.studio)
    }
}

private struct HeaderCard: View {
    let openPaywall: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Care Scenes for beginner aquarists")
                .font(.largeTitle.bold())
            Text("Turn one real tank moment into readings, observation, cue color, and saved context.")
                .foregroundStyle(.secondary)
            Button("View Premium stage themes", action: openPaywall)
                .buttonStyle(.bordered)
        }
    }
}

private struct LatestSceneCard: View {
    let record: CareSceneRecord
    let open: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            TankStageCard(draft: record.draft, evaluation: Evaluation(cue: record.cue, reason: record.reason, comparison: record.changedFromPrevious))
            ComparisonStrip(text: record.changedFromPrevious)
            Button("Review your Care Scene changes.", action: open).buttonStyle(.borderedProminent)
        }
    }
}

private struct EmptyCareSceneCard: View {
    let start: () -> Void
    let privacy: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            TankStageCard(draft: CareSceneDraft(), evaluation: CareSceneEngine.evaluate(CareSceneDraft(), previous: nil))
            Text("Start your first Care Scene.").font(.title2.bold())
            Text("Log a tank stage, pH/ammonia/nitrate or a not-tested state, then add one living-scene observation.")
                .foregroundStyle(.secondary)
            HStack {
                Button("Start your first Care Scene.", action: start).buttonStyle(.borderedProminent)
                Button("Privacy and AI boundary", action: privacy).buttonStyle(.bordered)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

private struct PremiumTeaser: View {
    let isUnlocked: Bool
    let open: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Text("Premium is additive").font(.headline); Spacer(); Text(isUnlocked ? "Unlocked" : "Optional") }
            Text("The first one-tank Care Scene loop is never paywalled. Premium adds multiple tanks, longer local history, export, and stage themes.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button(isUnlocked ? "Review Premium" : "View Premium", action: open)
        }
        .padding()
        .background(Color.teal.opacity(0.10), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct ToastBanner: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial, in: Capsule())
            .padding()
            .accessibilityLabel(text)
    }
}
