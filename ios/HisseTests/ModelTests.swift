import Foundation
import Testing
@testable import Hisse

struct ModelTests {
    @Test func tractionsPlanFromMax() {
        let plan = Exercise.tractions.buildPlan(13)
        #expect(plan.count == 6)
        #expect(plan[0] == SessionPlan(sets: [6, 8, 6, 6, 8], rest: 120, restDaysAfter: 1))
        #expect(plan.map(\.restDaysAfter) == [1, 1, 2, 1, 1, 2])
    }

    @Test func pompesPlanPicksLevelTable() {
        #expect(Exercise.pompes.buildPlan(5).count == 6)
        #expect(Exercise.pompes.buildPlan(33).count == 3)
        #expect(Exercise.pompes.buildPlan(500).last!.sets.last == 60)
    }

    @Test func levelsAndGoal() {
        let l = Exercise.tractions.level(for: 13)
        #expect(l.label == "05" && l.range == "12–15")
        #expect(Exercise.tractions.cycleGoal(for: 13) == 16)
        #expect(Exercise.tractions.level(for: 80).range == "46 et +")
        #expect(Exercise.tractions.cycleGoal(for: 48) == 50)
    }

    @Test func availabilityAfterRest() {
        let today = Day.parse("2026-12-10")
        let plan = Exercise.tractions.buildPlan(13)
        var p = Program(max: 13, start: "2026-12-01", done: [CompletedSession(reps: [1], date: "2026-12-09")])
        var a = Availability(program: p, plan: plan, today: today)
        #expect(a.resting && a.nextIndex == 1 && a.text == "disponible demain")
        // Skipped sessions impose no rest.
        p.done = [CompletedSession(reps: [], date: "2026-12-10", skipped: true)]
        a = Availability(program: p, plan: plan, today: today)
        #expect(!a.resting && a.text == "disponible aujourd'hui")
    }

    @Test func formatting() {
        #expect(formatRest(90) == "1 min 30" && formatRest(120) == "2 min" && formatRest(45) == "45 s")
        #expect(formatClock(125) == "2:05")
        #expect(describeRecovery(Exercise.tractions.buildPlan(13)) == "1 jour après les séances 1, 2, 4 et 5. 2 jours après les séances 3 et 6.")
    }

    @Test func storeFlowAndWebJsonShape() throws {
        let defaults = UserDefaults(suiteName: "hisse-tests")!
        defaults.removePersistentDomain(forName: "hisse-tests")
        let store = ExerciseStore(.tractions, defaults: defaults)
        #expect(store.isDemo)
        store.startCycle(max: 10)
        store.validateSet()
        #expect(store.progress.current == 1 && store.progress.timer.endsAt != nil)
        store.validateSet() // blocked while resting
        #expect(store.progress.current == 1)
        store.markSessionsDone(count: 3)
        #expect(store.program!.done.count == 3 && store.workout == nil)
        store.undoSkippedSession()
        #expect(store.program!.done.count == 2)
        let raw = try #require(defaults.string(forKey: "hisse:state"))
        #expect(raw.contains("\"skipped\":true") && raw.contains("\"max\":10"))
        #expect(ExerciseStore(.tractions, defaults: defaults).program == store.program)
    }
}
