import Foundation
import SwiftUI

enum TankStage: String, CaseIterable, Identifiable, Codable {
    case plantedCove = "Planted Cove"
    case riverShelf = "River Shelf"
    case moonlitReef = "Moonlit Reef"

    var id: String { rawValue }
    var accent: Color {
        switch self {
        case .plantedCove: .green
        case .riverShelf: .cyan
        case .moonlitReef: .indigo
        }
    }
}

enum Observation: String, CaseIterable, Identifiable, Codable {
    case fishActivity = "Fish activity"
    case plantColor = "Plant color"
    case cloudyWater = "Cloudy water"
    case algae = "Algae"
    case appetite = "Appetite"

    var id: String { rawValue }
}

enum CareCue: String, Codable, CaseIterable {
    case stable = "Stable"
    case watch = "Watch"
    case intervene = "Intervene"

    var tint: Color {
        switch self {
        case .stable: .teal
        case .watch: .orange
        case .intervene: .red
        }
    }
}

struct WaterReading: Codable, Equatable {
    var value: Double?
    var notTested: Bool

    static let notTested = WaterReading(value: nil, notTested: true)

    var displayText: String {
        if notTested { return "Not tested" }
        guard let value else { return "Missing" }
        return String(format: "%.2f", value)
    }
}

struct CareSceneDraft: Codable, Equatable {
    var title = "Evening tank check"
    var tankName = "Home tank"
    var stage: TankStage = .plantedCove
    var ph = WaterReading(value: 7.2, notTested: false)
    var ammonia = WaterReading(value: 0.0, notTested: false)
    var nitrate = WaterReading(value: 10.0, notTested: false)
    var observation: Observation = .fishActivity
    var note = "Fish are active near the planted corner."
    var aiSuggestionAccepted = false

    var isReady: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !tankName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}

struct CareSceneRecord: Identifiable, Codable, Equatable {
    let id: UUID
    var createdAt: Date
    var draft: CareSceneDraft
    var cue: CareCue
    var reason: String
    var changedFromPrevious: String

    init(id: UUID = UUID(), createdAt: Date = .now, draft: CareSceneDraft, cue: CareCue, reason: String, changedFromPrevious: String) {
        self.id = id
        self.createdAt = createdAt
        self.draft = draft
        self.cue = cue
        self.reason = reason
        self.changedFromPrevious = changedFromPrevious
    }
}

struct PrivacyChoice: Codable, Equatable {
    var optionalAIRoutingAllowed = false
    var localExportAllowed = true
}

struct Evaluation: Equatable {
    var cue: CareCue
    var reason: String
    var comparison: String
}

enum CareSceneSaveError: LocalizedError, Equatable {
    case simulated
    case premiumRequiredMultipleTanks
    case encodingFailed(String)

    var errorDescription: String? {
        switch self {
        case .simulated:
            return "Couldn’t save this Care Scene. Try again."
        case .premiumRequiredMultipleTanks:
            return "Premium unlocks multiple tanks. Your first tank remains free."
        case .encodingFailed(let message):
            return "Couldn’t save this Care Scene: \(message)"
        }
    }
}


enum PremiumPolicy {
    static let freeHistoryLimit = 3
    static let freeStage: TankStage = .plantedCove

    static func isStageUnlocked(_ stage: TankStage, premium: Bool) -> Bool {
        premium || stage == freeStage
    }

    static func visibleHistory<T>(_ records: [T], premium: Bool) -> [T] {
        premium ? records : Array(records.prefix(freeHistoryLimit))
    }

    static func normalizedTankName(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    static func canUseTank(named tankName: String, existingTankNames: [String], premium: Bool) -> Bool {
        if premium { return true }
        let normalized = normalizedTankName(tankName)
        let existing = Set(existingTankNames.map(normalizedTankName).filter { !$0.isEmpty })
        return existing.isEmpty || existing == [normalized]
    }
}
