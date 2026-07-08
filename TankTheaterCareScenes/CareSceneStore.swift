import Foundation
import Combine

@MainActor
final class CareSceneStore: ObservableObject {
    @Published private(set) var records: [CareSceneRecord] = []
    @Published var draft = CareSceneDraft() { didSet { persistDraft() } }
    @Published var privacyChoice = PrivacyChoice() { didSet { persistPrivacy() } }
    @Published var banner: String?
    @Published var lastError: CareSceneSaveError?
    @Published var simulateNextSaveFailure = false

    private let fileURL: URL
    private let defaults: UserDefaults
    private let draftKey = "tanktheater.v2.draft"
    private let privacyKey = "tanktheater.v2.privacy"
    private let pendingIntentTitleKey = "pendingCareSceneTitle"

    init(directory: URL? = nil, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let base = directory ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        self.fileURL = base.appendingPathComponent("tanktheater-v2-care-scenes.json")
        load()
    }

    var latestRecord: CareSceneRecord? { records.first }
    var previousRecord: CareSceneRecord? { records.dropFirst().first }

    func consumePendingShortcutDraft() {
        applyPendingIntentTitleIfNeeded()
    }

    func beginNewScene() {
        draft = CareSceneDraft()
        applyPendingIntentTitleIfNeeded()
        banner = nil
        lastError = nil
    }

    func edit(_ record: CareSceneRecord) {
        draft = record.draft
        banner = "Review your Care Scene changes."
    }

    @discardableResult
    func saveDraft(replacing existingID: CareSceneRecord.ID? = nil, premiumUnlocked: Bool = false) -> Bool {
        guard draft.isReady else {
            fail(.encodingFailed("A title and tank name are required."))
            return false
        }
        guard !simulateNextSaveFailure else {
            simulateNextSaveFailure = false
            fail(.simulated)
            return false
        }

        let competingTankNames = records
            .filter { $0.id != existingID }
            .map { $0.draft.tankName }
        guard PremiumPolicy.canUseTank(named: draft.tankName, existingTankNames: competingTankNames, premium: premiumUnlocked) else {
            fail(.premiumRequiredMultipleTanks)
            return false
        }

        let prior = existingID.flatMap { id in records.first { $0.id != id } } ?? latestRecord
        let evaluation = CareSceneEngine.evaluate(draft, previous: prior)
        var candidate = records
        if let existingID, let index = candidate.firstIndex(where: { $0.id == existingID }) {
            let existing = candidate[index]
            candidate[index] = CareSceneRecord(id: existing.id, createdAt: existing.createdAt, draft: draft, cue: evaluation.cue, reason: evaluation.reason, changedFromPrevious: evaluation.comparison)
        } else {
            let record = CareSceneRecord(draft: draft, cue: evaluation.cue, reason: evaluation.reason, changedFromPrevious: evaluation.comparison)
            candidate.insert(record, at: 0)
        }
        return persist(candidate, successMessage: "Care Scene saved.")
    }

    @discardableResult
    func delete(_ record: CareSceneRecord) -> Bool {
        let candidate = records.filter { $0.id != record.id }
        return persist(candidate, successMessage: "Deleted \(record.draft.title).")
    }

    func exportText(for record: CareSceneRecord) -> String {
        """
        \(record.draft.title) — \(record.cue.rawValue)
        Tank: \(record.draft.tankName)
        Stage: \(record.draft.stage.rawValue)
        Reason: \(record.reason)
        Note: \(record.draft.note)
        """
    }

    func clearAllLocalData() {
        records = []
        draft = CareSceneDraft()
        privacyChoice = PrivacyChoice()
        try? FileManager.default.removeItem(at: fileURL)
        defaults.removeObject(forKey: draftKey)
        defaults.removeObject(forKey: privacyKey)
        banner = "Local Care Scene data deleted."
    }

    private func fail(_ error: CareSceneSaveError) {
        lastError = error
        banner = error.errorDescription
    }

    private func persist(_ candidate: [CareSceneRecord], successMessage: String) -> Bool {
        do {
            let data = try JSONEncoder.tankTheaterV2.encode(candidate)
            try data.write(to: fileURL, options: [.atomic])
            records = candidate.sorted { $0.createdAt > $1.createdAt }
            lastError = nil
            banner = successMessage
            return true
        } catch {
            fail(.encodingFailed(error.localizedDescription))
            return false
        }
    }

    private func load() {
        if let data = try? Data(contentsOf: fileURL), let decoded = try? JSONDecoder.tankTheaterV2.decode([CareSceneRecord].self, from: data) {
            records = decoded.sorted { $0.createdAt > $1.createdAt }
        }
        if let data = defaults.data(forKey: draftKey), let decoded = try? JSONDecoder.tankTheaterV2.decode(CareSceneDraft.self, from: data) {
            draft = decoded
        }
        if let data = defaults.data(forKey: privacyKey), let decoded = try? JSONDecoder.tankTheaterV2.decode(PrivacyChoice.self, from: data) {
            privacyChoice = decoded
        }
        applyPendingIntentTitleIfNeeded()
    }

    private func applyPendingIntentTitleIfNeeded() {
        guard let title = defaults.string(forKey: pendingIntentTitleKey), !title.isEmpty else { return }
        draft.title = title
        defaults.removeObject(forKey: pendingIntentTitleKey)
        banner = "Shortcut draft ready. Review it before saving."
    }

    private func persistDraft() {
        if let data = try? JSONEncoder.tankTheaterV2.encode(draft) { defaults.set(data, forKey: draftKey) }
    }

    private func persistPrivacy() {
        if let data = try? JSONEncoder.tankTheaterV2.encode(privacyChoice) { defaults.set(data, forKey: privacyKey) }
    }
}

extension JSONEncoder {
    static var tankTheaterV2: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

extension JSONDecoder {
    static var tankTheaterV2: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
