import XCTest
@testable import TankTheaterCareScenes

final class CareSceneEngineTests: XCTestCase {
    func testUnsafeReadingIntervenes() {
        var draft = CareSceneDraft()
        draft.ammonia = WaterReading(value: 0.5, notTested: false)
        let result = CareSceneEngine.evaluate(draft, previous: nil)
        XCTAssertEqual(result.cue, .intervene)
        XCTAssertTrue(result.reason.contains("action"))
    }

    func testNotTestedReadingWatches() {
        var draft = CareSceneDraft()
        draft.ph = .notTested
        let result = CareSceneEngine.evaluate(draft, previous: nil)
        XCTAssertEqual(result.cue, .watch)
        XCTAssertTrue(CareSceneEngine.manualSuggestion(for: draft).contains("no AI"))
    }


    func testPremiumPolicyKeepsFirstLoopFreeAndLocksExtras() {
        XCTAssertTrue(PremiumPolicy.isStageUnlocked(.plantedCove, premium: false))
        XCTAssertFalse(PremiumPolicy.isStageUnlocked(.riverShelf, premium: false))
        XCTAssertTrue(PremiumPolicy.isStageUnlocked(.moonlitReef, premium: true))
        XCTAssertEqual(PremiumPolicy.visibleHistory([1, 2, 3, 4, 5], premium: false), [1, 2, 3])
    }



    @MainActor
    func testFreeUserCannotSaveSecondTankButPremiumCan() throws {
        let directory = try XCTUnwrap(FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "TankTheaterMultiTankTests.\(UUID().uuidString)"))
        let store = CareSceneStore(directory: directory, defaults: defaults)
        store.draft.tankName = "Kitchen tank"
        XCTAssertTrue(store.saveDraft(premiumUnlocked: false))
        store.draft.tankName = "Office tank"
        XCTAssertFalse(store.saveDraft(premiumUnlocked: false))
        XCTAssertEqual(store.lastError, .premiumRequiredMultipleTanks)
        XCTAssertTrue(store.saveDraft(premiumUnlocked: true))
        XCTAssertEqual(Set(store.records.map { $0.draft.tankName }), ["Kitchen tank", "Office tank"])
    }

    @MainActor
    func testMalformedBlankTitleDoesNotSaveAndCanRecover() throws {
        let directory = try XCTUnwrap(FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "TankTheaterMalformedTests.\(UUID().uuidString)"))
        let store = CareSceneStore(directory: directory, defaults: defaults)
        store.draft.title = "   "
        XCTAssertFalse(store.saveDraft())
        XCTAssertTrue(store.records.isEmpty)
        XCTAssertTrue(store.banner?.contains("Couldn’t save this Care Scene") == true)
        store.draft.title = "Recovered tank check"
        XCTAssertTrue(store.saveDraft())
    }

    @MainActor
    func testShortcutPendingTitleCreatesEditableDraftNotSavedRecord() throws {
        let directory = try XCTUnwrap(FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "TankTheaterShortcutTests.\(UUID().uuidString)"))
        defaults.set("Shortcut staged 🐟 review", forKey: "pendingCareSceneTitle")
        let store = CareSceneStore(directory: directory, defaults: defaults)
        XCTAssertEqual(store.draft.title, "Shortcut staged 🐟 review")
        XCTAssertTrue(store.records.isEmpty, "Shortcut handoff must not autonomously save a Care Scene")
        XCTAssertNil(defaults.string(forKey: "pendingCareSceneTitle"))
    }

    @MainActor
    func testOversizedUnicodeDraftPersistsWithoutClaimingLiveData() throws {
        let directory = try XCTUnwrap(FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "TankTheaterUnicodeTests.\(UUID().uuidString)"))
        let store = CareSceneStore(directory: directory, defaults: defaults)
        store.draft.note = String(repeating: " algae✓水 ", count: 600)
        XCTAssertTrue(store.saveDraft())
        let reloaded = CareSceneStore(directory: directory, defaults: defaults)
        XCTAssertEqual(reloaded.records.first?.draft.note, store.draft.note)
    }

    @MainActor
    func testDraftPersistsBeforeSave() throws {
        let directory = try XCTUnwrap(FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "TankTheaterDraftTests.\(UUID().uuidString)"))
        let store = CareSceneStore(directory: directory, defaults: defaults)
        store.draft.title = "Shortcut review draft"
        let reloaded = CareSceneStore(directory: directory, defaults: defaults)
        XCTAssertEqual(reloaded.draft.title, "Shortcut review draft")
        XCTAssertTrue(reloaded.records.isEmpty)
    }

    @MainActor
    func testStoreCreatesEditsDeletesAndPersists() throws {
        let directory = try XCTUnwrap(FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "TankTheaterTests.\(UUID().uuidString)"))

        let store = CareSceneStore(directory: directory, defaults: defaults)
        XCTAssertTrue(store.saveDraft())
        XCTAssertEqual(store.records.count, 1)
        XCTAssertEqual(store.banner, "Care Scene saved.")

        let saved = try XCTUnwrap(store.records.first)
        store.edit(saved)
        store.draft.note = "Edited note"
        XCTAssertTrue(store.saveDraft(replacing: saved.id))
        XCTAssertEqual(store.records.count, 1)
        XCTAssertEqual(store.records.first?.draft.note, "Edited note")

        let reloaded = CareSceneStore(directory: directory, defaults: defaults)
        XCTAssertEqual(reloaded.records.count, 1)
        reloaded.delete(try XCTUnwrap(reloaded.records.first))
        XCTAssertTrue(reloaded.records.isEmpty)
    }

    @MainActor
    func testSaveFailureIsRecoverable() throws {
        let directory = try XCTUnwrap(FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "TankTheaterFailureTests.\(UUID().uuidString)"))
        let store = CareSceneStore(directory: directory, defaults: defaults)
        store.simulateNextSaveFailure = true
        XCTAssertFalse(store.saveDraft())
        XCTAssertEqual(store.lastError, .simulated)
        XCTAssertTrue(store.saveDraft())
    }

}
