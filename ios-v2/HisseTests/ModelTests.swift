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
}
