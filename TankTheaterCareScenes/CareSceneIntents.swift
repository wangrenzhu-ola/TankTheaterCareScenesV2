import AppIntents
import Foundation

struct DraftCareSceneIntent: AppIntent {
    static var title: LocalizedStringResource = "Draft Care Scene"
    static var description = IntentDescription("Stages an editable Care Scene draft and opens the app for review. It never saves a Care Scene automatically.")
    static var openAppWhenRun = true

    @Parameter(title: "Care Scene Title") var titleText: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        UserDefaults.standard.set(titleText, forKey: "pendingCareSceneTitle")
        return .result(dialog: "Draft staged. Open TankTheater to review and save this Care Scene manually.")
    }
}

struct TankTheaterShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: DraftCareSceneIntent(),
            phrases: ["Draft a \(.applicationName) Care Scene"],
            shortTitle: "Draft Care Scene",
            systemImageName: "fish"
        )
    }
}
