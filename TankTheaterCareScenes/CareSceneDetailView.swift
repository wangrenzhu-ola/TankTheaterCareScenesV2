import SwiftUI

struct CareSceneDetailView: View {
    @EnvironmentObject private var store: CareSceneStore
    @EnvironmentObject private var premium: PremiumStore
    @State private var showDeleteConfirm = false
    @State private var showExport = false
    @State private var editing = false
    @State private var showPaywall = false

    let recordID: CareSceneRecord.ID
    private var record: CareSceneRecord? { store.records.first { $0.id == recordID } }

    var body: some View {
        Group {
            if let record {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        TankStageCard(draft: record.draft, evaluation: Evaluation(cue: record.cue, reason: record.reason, comparison: record.changedFromPrevious))
                        ComparisonStrip(text: record.changedFromPrevious)
                        detailRows(record)
                        HStack {
                            Button("Edit") { store.edit(record); editing = true }.buttonStyle(.borderedProminent)
                            Button("Export") { premium.isPremiumUnlocked ? (showExport = true) : (showPaywall = true) }.buttonStyle(.bordered)
                            Button("Delete", role: .destructive) { showDeleteConfirm = true }.buttonStyle(.bordered)
                        }
                    }
                    .padding()
                }
            } else {
                ContentUnavailableView("Care Scene not found", systemImage: "fish", description: Text("Return home and create another Care Scene."))
            }
        }
        .navigationTitle(record?.draft.title ?? "Care Scene")
        .sheet(isPresented: $editing) { NavigationStack { CareSceneStudioView(mode: .edit(recordID)) } }
        .sheet(isPresented: $showExport) { if let record { ExportSheet(text: store.exportText(for: record)) } }
        .sheet(isPresented: $showPaywall) { NavigationStack { PaywallView() } }
        .alert("Delete this Care Scene?", isPresented: $showDeleteConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) { if let record { store.delete(record) } }
        } message: { Text(record?.draft.title ?? "This Care Scene") }
    }

    private func detailRows(_ record: CareSceneRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            LabeledContent("Tank", value: record.draft.tankName)
            LabeledContent("Observation", value: record.draft.observation.rawValue)
            LabeledContent("pH", value: record.draft.ph.displayText)
            LabeledContent("Ammonia", value: record.draft.ammonia.displayText)
            LabeledContent("Nitrate", value: record.draft.nitrate.displayText)
            Text(record.draft.note).foregroundStyle(.secondary)
        }
        .padding()
        .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct ExportSheet: View {
    @Environment(\.dismiss) private var dismiss
    let text: String

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("Local export preview").font(.title2.bold())
                Text(text).textSelection(.enabled)
                Text("Premium unlocks longer history export. This preview never uploads data.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding()
            .navigationTitle("Export")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
