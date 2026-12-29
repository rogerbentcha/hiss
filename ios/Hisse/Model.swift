import Foundation
import SwiftUI

// Port of src/types/program.ts, src/lib/exercises.ts, src/lib/program.ts and src/lib/dates.ts.
// Same JSON shape as the web app's localStorage, so the logic stays 1:1.

enum ExerciseId: String, Codable, CaseIterable, Hashable { case tractions, pompes }

struct SessionPlan: Hashable {
    var sets: [Int]
    /// Minimum rest between two sets, in seconds.
    var rest: Int
    /// Minimum rest days before the next session.
    var restDaysAfter: Int
}

struct CompletedSession: Codable, Hashable {
    var reps: [Int]
    var date: String
    /// Validated without doing it in the app: no reps, no rest imposed after.
    var skipped: Bool?
}

struct Program: Codable, Hashable {
    var max: Int
    var start: String
    var done: [CompletedSession]
}

struct StoredState: Codable {
    var program: Program?
    var history: [Program] = []
}

struct RestTimerState: Codable, Hashable {
    /// Seconds left while paused (or duration at last (re)start while running).
    var left: Int
    /// End time in ms since 1970 while running, else nil.
    var endsAt: Double?
    static let idle = RestTimerState(left: 0, endsAt: nil)
}

struct WorkoutProgress: Codable {
    var sessionIndex: Int
    var programStart: String
    var current: Int
    var reps: [Int?]
    var value: Int
    var timer: RestTimerState
}

enum SessionStatus { case done, available, resting, locked
    var label: String {
        switch self { case .done: "Faite"; case .available: "Disponible"; case .resting: "En repos"; case .locked: "À venir" }
    }
}

struct Level { let index: Int, min: Int, max: Int, label: String, range: String }

// MARK: - Exercises

struct Exercise: Identifiable {
    let id: ExerciseId
    let name: String
    let singular: String
    let plural: String
    let goal: Int
    let levels: [(Int, Int)]
    let maxReps: Int
    let defaultMax: Int
    let buildPlan: @MainActor (Int) -> [SessionPlan]
    let demo: (Int, [[Int]])
    let tagline, pitch, testQuestion, form, progress: String
    let symbol: String
    let primary: Color
    let primaryMuted: Color
    let storageKeys: (state: String, workout: String)

    static subscript(id: ExerciseId) -> Exercise { id == .tractions ? tractions : pompes }
    static let all = [tractions, pompes]

    func createDemo(today: Date = Day.today) -> Program {
        let first = Day.iso(Day.add(today, -4)), second = Day.iso(Day.add(today, -2))
        return Program(max: demo.0, start: first, done: [
            CompletedSession(reps: demo.1[0], date: first),
            CompletedSession(reps: demo.1[1], date: second),
        ])
    }
}

/// Rest days after each session (1, 2, 4, 5 → 1 day; 3, 6 → 2 days).
private let sixDayRest = [1, 1, 2, 1, 1, 2]

private func tractionsPlan(_ max: Int) -> [SessionPlan] {
    func pct(_ p: Double) -> Int { Swift.max(1, Int((Double(max) * p).rounded())) }
    return sixDayRest.enumerated().map { k, restDaysAfter in
        let k = Double(k)
        let core = pct(0.45 + 0.04 * k)
        return SessionPlan(sets: [pct(0.45 + 0.05 * k), pct(0.6 + 0.05 * k), core, core, pct(0.6 + 0.04 * k)],
                           rest: 120, restDaysAfter: restDaysAfter)
    }
}

private func sixDays(_ days: [[Int]]) -> [SessionPlan] {
    days.enumerated().map { k, sets in SessionPlan(sets: sets, rest: [60, 90, 120][k % 3], restDaysAfter: sixDayRest[k]) }
}

private func threeDays(_ d1: [Int], _ d2: [Int], _ d3: [Int]) -> [SessionPlan] {
    [SessionPlan(sets: d1, rest: 60, restDaysAfter: 1), SessionPlan(sets: d2, rest: 45, restDaysAfter: 1),
     SessionPlan(sets: d3, rest: 45, restDaysAfter: 2)]
}

private let pompesPlans: [[SessionPlan]] = [
    sixDays([[2, 3, 2, 2, 3], [3, 4, 2, 3, 4], [4, 5, 4, 4, 5], [5, 6, 4, 4, 6], [5, 6, 4, 4, 7], [5, 7, 5, 5, 7]]),
    sixDays([[5, 6, 4, 4, 5], [6, 7, 6, 6, 7], [8, 10, 7, 7, 10], [9, 11, 8, 8, 11], [10, 12, 9, 9, 13], [12, 13, 10, 10, 15]]),
    sixDays([[8, 9, 7, 7, 8], [9, 10, 8, 8, 10], [11, 13, 9, 9, 13], [12, 14, 10, 10, 15], [13, 15, 11, 11, 17], [14, 16, 13, 13, 19]]),
    sixDays([[12, 17, 13, 13, 17], [14, 19, 14, 14, 19], [16, 21, 15, 15, 21], [18, 22, 16, 16, 21], [20, 25, 20, 20, 23], [23, 28, 22, 22, 25]]),
    sixDays([[14, 18, 14, 14, 20], [20, 25, 15, 15, 23], [20, 27, 18, 18, 25], [21, 25, 21, 21, 27], [25, 29, 25, 25, 30], [29, 33, 29, 29, 33]]),
    threeDays([17, 19, 15, 15, 20], [10, 10, 13, 13, 10, 10, 9, 25], [13, 13, 15, 15, 12, 12, 10, 30]),
    threeDays([22, 24, 20, 20, 25], [15, 15, 18, 18, 15, 15, 14, 30], [18, 18, 20, 20, 17, 17, 15, 35]),
    threeDays([27, 29, 25, 25, 35], [19, 19, 22, 22, 18, 18, 22, 35], [20, 20, 24, 24, 20, 20, 22, 40]),
    threeDays([30, 34, 30, 30, 40], [19, 19, 23, 23, 19, 19, 22, 37], [20, 20, 27, 27, 21, 21, 21, 44]),
    threeDays([30, 39, 35, 35, 42], [20, 20, 23, 23, 20, 20, 18, 18, 53], [22, 22, 30, 30, 25, 25, 18, 18, 55]),
    threeDays([30, 44, 40, 40, 55], [22, 22, 27, 27, 24, 23, 18, 18, 58], [26, 26, 33, 33, 26, 26, 22, 22, 60]),
    threeDays([35, 49, 45, 45, 55], [22, 22, 30, 30, 24, 24, 18, 18, 59], [28, 28, 35, 35, 27, 27, 23, 23, 60]),
]

private let pompesLevels = [(0, 5), (6, 10), (11, 20), (21, 25), (26, 30), (31, 35), (36, 40), (41, 45), (46, 50), (51, 55), (56, 60), (61, 100)]

extension Exercise {
    static let tractions = Exercise(
        id: .tractions, name: "Tractions", singular: "traction", plural: "tractions", goal: 50,
        levels: [(0, 3), (4, 5), (6, 8), (9, 11), (12, 15), (16, 20), (21, 25), (26, 30), (31, 35), (36, 40), (41, 45), (46, 50)],
        maxReps: 99, defaultMax: 8, buildPlan: tractionsPlan,
        demo: (13, [[6, 8, 6, 6, 10], [7, 8, 6, 6, 9]]),
        tagline: "Ton programme de tractions, de ta première répétition jusqu'à 50.",
        pitch: "De ta première répétition jusqu'à 50 d'affilée.",
        testQuestion: "Combien de tractions fais-tu ?",
        form: "Bras tendus en bas, menton au-dessus de la barre, sans élan.",
        progress: "Un calendrier de suivi et un test tous les 15 jours pour monter de niveau.",
        symbol: "figure.climbing", primary: Theme.lime, primaryMuted: Theme.limeMuted,
        storageKeys: ("hisse:state", "hisse:workout"))

    static let pompes = Exercise(
        id: .pompes, name: "Pompes", singular: "pompe", plural: "pompes", goal: 100,
        levels: pompesLevels, maxReps: 199, defaultMax: 12,
        buildPlan: { max in pompesPlans[pompesLevels.firstIndex { max <= $0.1 } ?? pompesPlans.count - 1] },
        demo: (14, [[8, 9, 7, 7, 10], [9, 10, 8, 8, 11]]),
        tagline: "Ton programme de pompes, jusqu'à 100 d'affilée.",
        pitch: "Jusqu'à 100 pompes d'affilée, en 6 à 10 semaines.",
        testQuestion: "Combien de pompes fais-tu ?",
        form: "Corps gainé et aligné, poitrine près du sol, bras tendus en haut.",
        progress: "Un calendrier de suivi et un test à la fin de chaque cycle pour monter de niveau.",
        symbol: "figure.core.training", primary: Theme.sky, primaryMuted: Theme.skyMuted,
        storageKeys: ("hisse:pompes:state", "hisse:pompes:workout"))
}

// MARK: - Levels & plan

extension Exercise {
    func clamp(_ value: Int) -> Int { Swift.max(0, Swift.min(maxReps, value)) }

    func level(for max: Int) -> Level {
        let index = levels.firstIndex { max >= $0.0 && max <= $0.1 } ?? levels.count - 1
        let (lo, hi) = levels[index]
        let isLast = index == levels.count - 1
        return Level(index: index, min: lo, max: hi, label: String(format: "%02d", index + 1),
                     range: isLast ? "\(lo) et +" : "\(lo)–\(hi)")
    }

    /// Max to reach at the next test: the next level, then the final goal.
    func cycleGoal(for max: Int) -> Int {
        let l = level(for: max)
        return l.index == levels.count - 1 ? goal : l.max + 1
    }
}

func formatTarget(_ target: Int, _ i: Int, _ count: Int) -> String { i == count - 1 ? "\(target)+" : "\(target)" }
func formatRestDays(_ d: Int) -> String { "\(d) \(d > 1 ? "jours" : "jour")" }

/// 120 → « 2 min », 90 → « 1 min 30 », 45 → « 45 s ».
func formatRest(_ seconds: Int) -> String {
    let m = seconds / 60, s = seconds % 60
    if m == 0 { return "\(s) s" }
    return s > 0 ? "\(m) min \(String(format: "%02d", s))" : "\(m) min"
}

/// 125 → « 2:05 »
func formatClock(_ seconds: Int) -> String { let s = max(0, seconds); return "\(s / 60):\(String(format: "%02d", s % 60))" }

private func spread(_ values: [Int], _ format: (Int) -> String) -> String {
    let lo = values.min() ?? 0, hi = values.max() ?? 0
    return lo == hi ? format(lo) : "\(format(lo)) à \(format(hi))"
}

func describeRest(_ plan: [SessionPlan]) -> String { spread(plan.map(\.rest), formatRest) }
func describeSetCount(_ plan: [SessionPlan]) -> String { spread(plan.map(\.sets.count)) { "\($0)" } }
func restVaries(_ plan: [SessionPlan]) -> Bool { Set(plan.map(\.rest)).count > 1 }

/// « 1, 2, 4 et 5 »
private func joinFr(_ items: [Int]) -> String {
    let s = items.map(String.init)
    return s.count < 2 ? s.joined() : s.dropLast().joined(separator: ", ") + " et " + s.last!
}

/// « 1 jour après les séances 1, 2, 4 et 5. 2 jours après les séances 3 et 6. »
func describeRecovery(_ plan: [SessionPlan]) -> String {
    let byDays = Dictionary(grouping: plan.indices, by: { plan[$0].restDaysAfter })
    return byDays.keys.sorted().map { days in
        let sessions = byDays[days]!.map { $0 + 1 }
        return "\(formatRestDays(days)) après \(sessions.count > 1 ? "les séances" : "la séance") \(joinFr(sessions))."
    }.joined(separator: " ")
}

/// Rests plus ~40 s per set.
func estimateDuration(_ s: SessionPlan) -> String {
    let n = s.sets.count
    return "≈ \(Int((Double((n - 1) * s.rest + n * 40) / 60).rounded())) min"
}

// MARK: - Availability

struct Availability {
    let nextIndex: Int
    let cycleDone: Bool
    let availableFrom: Date
    let resting: Bool
    let text: String
    let longText: String

    /// No fixed dates: the next session opens once the rest after the previous one is over.
    init(program: Program, plan: [SessionPlan], today: Date = Day.today) {
        let done = Array(program.done.prefix(plan.count))
        var from = today
        // A session validated without tracking imposes no rest: we don't know when it was done.
        if let last = done.last, last.skipped != true {
            from = Day.add(Day.parse(last.date), plan[done.count - 1].restDaysAfter + 1)
        }
        let resting = from > today
        func label(_ f: DateFormatter) -> String {
            !resting ? "disponible aujourd'hui"
                : Day.cal.isDate(from, inSameDayAs: Day.add(today, 1)) ? "disponible demain"
                : "disponible le \(f.string(from: from))"
        }
        nextIndex = done.count
        cycleDone = done.count >= plan.count
        availableFrom = from
        self.resting = resting
        text = label(Day.short)
        longText = label(Day.long)
    }

    func status(of index: Int, in program: Program) -> SessionStatus {
        if index < program.done.count { return .done }
        if index == nextIndex { return resting ? .resting : .available }
        return .locked
    }
}

// MARK: - Dates

enum Day {
    static let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "fr_FR"); c.firstWeekday = 2; return c }()
    static var today: Date { cal.startOfDay(for: .now) }
    static func add(_ d: Date, _ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: d)! }

    static func iso(_ d: Date) -> String {
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }

    static func parse(_ s: String) -> Date {
        let p = s.split(separator: "-").compactMap { Int($0) }
        return cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2]))!
    }

    private static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter(); f.locale = Locale(identifier: "fr_FR"); f.dateFormat = format; return f
    }
    /// « lun. 3 nov. »
    static let short = formatter("EEE d MMM")
    /// « lundi 3 novembre »
    static let long = formatter("EEEE d MMMM")
    /// « novembre 2026 »
    static let month = formatter("LLLL yyyy")
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

// MARK: - Session list view model

struct SessionView: Identifiable {
    let index: Int
    var id: Int { index }
    var number: Int { index + 1 }
    let status: SessionStatus
    let plan: [Int]
    let reps: [Int]?
    let skipped: Bool
    let total: Int
    let plannedTotal: Int
    let headline: String
    let sub: String?

    static func build(_ e: Exercise, _ program: Program, _ sessions: [SessionPlan], _ a: Availability) -> [SessionView] {
        sessions.enumerated().map { index, s in
            let entry = index < program.done.count ? program.done[index] : nil
            let skipped = entry?.skipped == true
            let done = skipped ? nil : entry
            let planned = s.sets.reduce(0, +)
            var sub: String?
            if skipped { sub = "Validée sans suivi" }
            else if let done { sub = "Faite le \(Day.short.string(from: Day.parse(done.date)))" }
            else if index == a.nextIndex && a.resting { sub = a.text.capitalizedFirst }
            let total = done.map { $0.reps.reduce(0, +) } ?? planned
            return SessionView(
                index: index, status: a.status(of: index, in: program), plan: s.sets, reps: done?.reps, skipped: skipped,
                total: total, plannedTotal: planned,
                headline: done != nil ? "\(total) \(e.plural)" : skipped ? "\(planned) \(e.plural) prévues" : "\(planned) \(e.plural) minimum",
                sub: sub)
        }
    }
}
