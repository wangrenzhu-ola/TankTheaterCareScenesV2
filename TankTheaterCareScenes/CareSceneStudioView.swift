import SwiftUI

struct CareSceneStudioView: View {
    enum Mode: Hashable { case create, edit(CareSceneRecord.ID) }

    @EnvironmentObject private var store: CareSceneStore
    @EnvironmentObject private var premium: PremiumStore
    @Environment(\.dismiss) private var dismiss
    @State private var showManualSuggestion = false
    @State private var showDiscardAlert = false

    let mode: Mode

    private var evaluation: Evaluation { CareSceneEngine.evaluate(store.draft, previous: store.latestRecord) }
    private var navigationTitle: String { mode.isEditing ? "Edit Care Scene" : "Care Scene Studio" }

    var body: some View {
        Form {
            if let message = store.lastError?.errorDescription { errorSection(message) }
            Section("Miniature stage") {
                TankStageCard(draft: store.draft, evaluation: evaluation)
                Picker("Tank stage", selection: $store.draft.stage) {
                    ForEach(TankStage.allCases.filter { PremiumPolicy.isStageUnlocked($0, premium: premium.isPremiumUnlocked) }) { Text($0.rawValue).tag($0) }
                }
                if !premium.isPremiumUnlocked {
                    Label("Premium locked stage themes: River Shelf and Moonlit Reef", systemImage: "lock.fill")
                        .foregroundStyle(.orange)
                }
            }
            Section("Care Scene fields") {
                TextField("Care Scene title", text: $store.draft.title)
                TextField("Tank name", text: $store.draft.tankName)
                if !premium.isPremiumUnlocked {
                    Text("Free users keep one tank name. Premium unlocks multiple local tanks.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                Picker("Observation", selection: $store.draft.observation) {
                    ForEach(Observation.allCases) { Text($0.rawValue).tag($0) }
                }
                TextField("Editable note", text: $store.draft.note, axis: .vertical)
                    .lineLimit(3, reservesSpace: true)
            }
            ReadingSection(title: "pH", reading: $store.draft.ph, range: 0...14)
            ReadingSection(title: "Ammonia ppm", reading: $store.draft.ammonia, range: 0...2)
            ReadingSection(title: "Nitrate ppm", reading: $store.draft.nitrate, range: 0...80)
            Section("AI/manual fallback") {
                Text("Manual rules fully deliver v2. Optional cleanup is editable, skippable, and confirmed before save.")
                Button("Preview editable manual suggestion") { showManualSuggestion = true }
                    .accessibilityLabel("Open optional AI and manual fallback suggestion")
            }
            Section {
                Button("Save this Care Scene.", action: save).buttonStyle(.borderedProminent)
                Button("Preview save failure banner") { store.simulateNextSaveFailure = true; _ = store.saveDraft(replacing: mode.recordID, premiumUnlocked: premium.isPremiumUnlocked) }
                    .foregroundStyle(.orange)
                Button("Discard draft", role: .destructive) { showDiscardAlert = true }
            }
        }
        .navigationTitle(navigationTitle)
        .sheet(isPresented: $showManualSuggestion) { ManualSuggestionSheet(draft: $store.draft) }
        .alert("Discard this Care Scene draft?", isPresented: $showDiscardAlert) {
            Button("Keep Editing", role: .cancel) {}
            Button("Discard", role: .destructive) { dismiss() }
        }
        .onAppear(perform: enforcePremiumStageBoundary)
        .scrollDismissesKeyboard(.interactively)
    }

    private func errorSection(_ message: String) -> some View {
        Section {
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Button("Retry save") { save() }
        }
    }

    private func save() {
        enforcePremiumStageBoundary()
        if store.saveDraft(replacing: mode.recordID, premiumUnlocked: premium.isPremiumUnlocked) { dismiss() }
    }

    private func enforcePremiumStageBoundary() {
        if !PremiumPolicy.isStageUnlocked(store.draft.stage, premium: premium.isPremiumUnlocked) {
            store.draft.stage = PremiumPolicy.freeStage
        }
    }
}

private extension CareSceneStudioView.Mode {
    var recordID: CareSceneRecord.ID? {
        if case .edit(let id) = self { id } else { nil }
    }
    var isEditing: Bool { recordID != nil }
}

private struct ReadingSection: View {
    let title: String
    @Binding var reading: WaterReading
    let range: ClosedRange<Double>

    var body: some View {
        Section(title) {
            Toggle("Not tested", isOn: Binding(get: { reading.notTested }, set: setNotTested))
            if !reading.notTested {
                Slider(value: Binding(get: { reading.value ?? range.lowerBound }, set: { reading.value = $0 }), in: range)
                Text(reading.displayText).monospacedDigit()
            }
        }
    }

    private func setNotTested(_ value: Bool) {
        reading.notTested = value
        if value { reading.value = nil } else if reading.value == nil { reading.value = range.lowerBound }
    }
}

private struct ManualSuggestionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var draft: CareSceneDraft

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("AI unavailable or declined? Manual flow still works.").font(.title2.bold())
                Text(CareSceneEngine.manualSuggestion(for: draft))
                    .padding()
                    .background(Color.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                Toggle("Mark suggestion as reviewed", isOn: $draft.aiSuggestionAccepted)
                Text("This sheet does not route data to AI and does not save automatically.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding()
            .navigationTitle("Manual fallback")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
