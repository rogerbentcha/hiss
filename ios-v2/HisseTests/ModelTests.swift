import Foundation
import Testing
@testable import Hisse

struct ModelTests {
    @Test func epleyCountsTheBodyForBodyweightMoves() {
        let e = Exercise.tractions
        // (75 + 10) × (1 + 6/30) − 75 = 27
        #expect(abs(e.estimatedMax(SetLog(reps: 6, kg: 10), bodyWeight: 75) - 27) < 0.001)
        #expect(e.estimatedMax([SetLog(reps: 0, kg: 50)], bodyWeight: 75) == nil)
        #expect(e.estimatedMax([SetLog(reps: 6, kg: 10), SetLog(reps: 3, kg: 20)], bodyWeight: 75)! > 27)
    }

    @Test func catalogIdsAreUnique() {
        #expect(Set(Exercise.catalog.map(\.id)).count == Exercise.catalog.count)
        for e in Exercise.catalog {
            #expect(!e.primary.isEmpty && !e.steps.isEmpty, "\(e.id)")
        }
    }

    @Test func weekdayStartsOnMonday() {
        let monday = Day.cal.date(from: DateComponents(year: 2026, month: 12, day: 28))!
        #expect(Day.weekday(monday) == 1)
        #expect(Day.weekday(Day.add(monday, 6)) == 7)
        #expect(Day.monday(of: Day.add(monday, 3)) == monday)
    }

    @Test func storeSavesAndReloads() throws {
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID())"))
        let store = AppStore(defaults: defaults)
        #expect(store.programs == [.example])

        var p = Program(name: "Dos", days: [2])
        p.entries.append(ProgramEntry(exerciseId: "tractions"))
        store.upsert(p)
        p.name = "Dos et bras"
        store.upsert(p)
        store.add(SessionLog(date: .now, programName: p.name, exercises: [ExerciseLog(exerciseId: "tractions", sets: [SetLog(reps: 8, kg: 0)])]))

        let reloaded = AppStore(defaults: defaults)
        #expect(reloaded.programs.count == 2)
        #expect(reloaded.programs(on: 2).map(\.name) == ["Dos et bras"])
        #expect(reloaded.history(of: "tractions").first?.sets == [SetLog(reps: 8, kg: 0)])
        #expect(reloaded.history(of: "pompes").isEmpty)
    }

    @Test func workoutLogsSetsAndMovesToNextExercise() throws {
        let store = AppStore(defaults: try #require(UserDefaults(suiteName: "test-\(UUID())")))
        let program = Program(name: "Test", entries: [ProgramEntry(exerciseId: "tractions", sets: 2, reps: 5, rest: 60),
                                                      ProgramEntry(exerciseId: "pompes", sets: 1, reps: 10, rest: 30)])
        store.start(program)
        store.setKg(5)
        store.validateSet()
        store.validateSet() // ignored: resting
        #expect(store.active?.done[0].count == 1)
        store.skipRest()
        store.setReps(4)
        store.validateSet()
        #expect(store.active?.entry == 1)
        #expect(store.active?.reps == 10)
        store.skipRest()
        store.validateSet()
        #expect(store.active?.isFinished == true)
        store.finishWorkout()

        #expect(store.active == nil)
        #expect(store.history(of: "tractions").first?.sets == [SetLog(reps: 5, kg: 5), SetLog(reps: 4, kg: 5)])
        #expect(store.lastKg("tractions") == 5)
        #expect(store.history(of: "pompes").first?.sets == [SetLog(reps: 10, kg: 0)])
    }
}
