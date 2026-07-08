import Foundation

enum CareSceneEngine {
    static func evaluate(_ draft: CareSceneDraft, previous: CareSceneRecord?) -> Evaluation {
        let cue: CareCue
        let reason: String

        if draft.ammonia.value ?? 0 > 0.25 || draft.nitrate.value ?? 0 >= 40 || draft.observation == .cloudyWater {
            cue = .intervene
            reason = "Water or visibility needs action before it becomes a bigger tank problem."
        } else if draft.ph.notTested || draft.ammonia.notTested || draft.nitrate.notTested || draft.observation == .algae || draft.observation == .appetite {
            cue = .watch
            reason = "One signal needs a follow-up reading or observation before you relax."
        } else {
            cue = .stable
            reason = "Readings and the living-scene observation look steady for this tank."
        }

        let comparison: String
        if let previous {
            comparison = previous.cue == cue
                ? "Still \(cue.rawValue) since \(previous.draft.title)."
                : "Changed from \(previous.cue.rawValue) to \(cue.rawValue)."
        } else {
            comparison = "First saved Care Scene for this tank."
        }
        return Evaluation(cue: cue, reason: reason, comparison: comparison)
    }

    static func manualSuggestion(for draft: CareSceneDraft) -> String {
        "Manual cue: \(draft.observation.rawValue.lowercased()) in \(draft.stage.rawValue). Edit this note yourself; no AI text is saved automatically."
    }
}
