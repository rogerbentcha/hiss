import Foundation

// MARK: - Catalog

/// Muscles drawn on the body figure; raw values are wger's muscle ids (Resources/Muscles/main-<id>.svg).
enum Muscle: Int, CaseIterable, Identifiable {
    case biceps = 1, shoulders = 2, serratus = 3, chest = 4, triceps = 5, abs = 6, calves = 7, glutes = 8
    case trapezius = 9, quads = 10, hamstrings = 11, lats = 12, brachialis = 13, obliques = 14, soleus = 15

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .biceps: "Biceps"
        case .shoulders: "Deltoïdes antérieurs"
        case .serratus: "Dentelé antérieur"
        case .chest: "Pectoraux"
        case .triceps: "Triceps"
        case .abs: "Abdominaux"
        case .calves: "Mollets"
        case .glutes: "Fessiers"
        case .trapezius: "Trapèzes et haut du dos"
        case .quads: "Quadriceps"
        case .hamstrings: "Ischio-jambiers"
        case .lats: "Grand dorsal"
        case .brachialis: "Brachial"
        case .obliques: "Obliques"
        case .soleus: "Soléaire"
        }
    }

    /// Drawn on the front figure, else on the back one.
    var isFront: Bool { ![.triceps, .calves, .glutes, .trapezius, .hamstrings, .lats, .soleus].contains(self) }
}

/// Fixed catalog shipped with the app. Muscles and steps adapted from yuhonas/free-exercise-db (Unlicense).
struct Exercise: Identifiable, Hashable {
    let id: String
    let name: String
    let symbol: String
    let primary: [Muscle]
    let secondary: [Muscle]
    let steps: [String]
    /// The body is the load: logged kg are added on top (0 kg = bodyweight only).
    let bodyweight: Bool

    static let catalog: [Exercise] = [.tractions, .pompes]
    static func find(_ id: String) -> Exercise? { catalog.first { $0.id == id } }

    static let tractions = Exercise(
        id: "tractions", name: "Tractions", symbol: "figure.climbing",
        primary: [.lats], secondary: [.biceps, .trapezius],
        steps: [
            "Saisis la barre paumes vers l'avant, mains un peu plus écartées que les épaules.",
            "Pars bras tendus, épaules engagées, corps gainé.",
            "Tire en ramenant les coudes vers les hanches jusqu'à passer le menton au-dessus de la barre. Expire en montant.",
            "Redescends lentement jusqu'à avoir les bras tendus. Inspire en descendant.",
        ],
        bodyweight: true)

    static let pompes = Exercise(
        id: "pompes", name: "Pompes", symbol: "figure.core.training",
        primary: [.chest], secondary: [.shoulders, .triceps],
        steps: [
            "Mains au sol, un peu plus écartées que les épaules, bras tendus.",
            "Corps gainé et aligné des épaules aux chevilles.",
            "Descends jusqu'à frôler le sol avec la poitrine, coudes à environ 45°. Inspire en descendant.",
            "Pousse pour revenir bras tendus. Expire en montant.",
        ],
        bodyweight: true)
}

// MARK: - Programs

/// One exercise in a program, with its fixed targets.
struct ProgramEntry: Codable, Hashable, Identifiable {
    var id = UUID()
    var exerciseId: String
    var sets = 3
    var reps = 8
    /// Seconds between two sets.
    var rest = 90

    var exercise: Exercise? { Exercise.find(exerciseId) }
}

struct Program: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    /// 1 = lundi … 7 = dimanche.
    var days: Set<Int> = []
    var entries: [ProgramEntry] = []

    static let example = Program(name: "Haut du corps", days: [1, 4], entries: [
        ProgramEntry(exerciseId: "tractions", sets: 4, reps: 6, rest: 120),
        ProgramEntry(exerciseId: "pompes", sets: 3, reps: 12, rest: 90),
    ])
}

// MARK: - History

struct SetLog: Codable, Hashable {
    var reps: Int
    /// Added load in kg (on top of the body for bodyweight moves).
    var kg: Double
}

struct ExerciseLog: Codable, Hashable {
    var exerciseId: String
    var sets: [SetLog]
}

struct SessionLog: Codable, Hashable, Identifiable {
    var id = UUID()
    var date: Date
    var programName: String
    var exercises: [ExerciseLog]
}

extension Exercise {
    /// Epley one-rep max, in kg: load × (1 + reps / 30). For bodyweight moves the body counts in the load
    /// and the result is the added kg you could lift once (can be negative for low reps at 0 kg).
    func estimatedMax(_ s: SetLog, bodyWeight: Double) -> Double {
        let body = bodyweight ? bodyWeight : 0
        return (s.kg + body) * (1 + Double(s.reps) / 30) - body
    }

    /// Best estimate over the sets that have reps.
    func estimatedMax(_ sets: [SetLog], bodyWeight: Double) -> Double? {
        sets.filter { $0.reps > 0 }.map { estimatedMax($0, bodyWeight: bodyWeight) }.max()
    }
}

// MARK: - Workout in progress

struct RestTimerState: Codable, Hashable {
    /// Seconds left while paused (or duration at last (re)start while running).
    var left: Int
    /// End time while running, else nil.
    var endsAt: Date?
    static let idle = RestTimerState(left: 0, endsAt: nil)

    func remaining(at now: Date = .now) -> Int {
        guard let endsAt else { return left }
        return max(0, min(left, Int(endsAt.timeIntervalSince(now).rounded(.up))))
    }

    static func start(_ seconds: Int, now: Date = .now) -> RestTimerState {
        RestTimerState(left: seconds, endsAt: now.addingTimeInterval(Double(seconds)))
    }
}

/// Saved after every change, so a workout survives the app being closed.
struct ActiveWorkout: Codable, Hashable {
    var program: Program
    var started = Date.now
    /// Index in `program.entries`.
    var entry = 0
    /// Sets done so far, one list per entry.
    var done: [[SetLog]]
    var reps: Int
    var kg: Double
    var timer = RestTimerState.idle

    var current: ProgramEntry? { program.entries.indices.contains(entry) ? program.entries[entry] : nil }
    var isFinished: Bool { current == nil }
    var setCount: Int { done.map(\.count).reduce(0, +) }
}

// MARK: - Formatting

func formatRestDays(_ d: Int) -> String { "\(d) \(d > 1 ? "jours" : "jour")" }

/// 120 → « 2 min », 90 → « 1 min 30 », 45 → « 45 s ».
func formatRest(_ seconds: Int) -> String {
    let m = seconds / 60, s = seconds % 60
    if m == 0 { return "\(s) s" }
    return s > 0 ? "\(m) min \(String(format: "%02d", s))" : "\(m) min"
}

/// 125 → « 2:05 »
func formatClock(_ seconds: Int) -> String { let s = max(0, seconds); return "\(s / 60):\(String(format: "%02d", s % 60))" }

/// 12.5 → « 12,5 »
func formatKg(_ kg: Double) -> String { kg.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "fr_FR"))) }

/// « +10 kg », « poids du corps », « 40 kg ».
func formatLoad(_ kg: Double, bodyweight: Bool) -> String {
    if !bodyweight { return "\(formatKg(kg)) kg" }
    return kg == 0 ? "poids du corps" : "\(kg > 0 ? "+" : "−")\(formatKg(abs(kg))) kg"
}

// MARK: - Dates

enum Day {
    static let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.locale = Locale(identifier: "fr_FR"); c.firstWeekday = 2; return c }()
    static var today: Date { cal.startOfDay(for: .now) }
    static func add(_ d: Date, _ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: d)! }

    /// 1 = lundi … 7 = dimanche.
    static func weekday(_ d: Date) -> Int { (cal.component(.weekday, from: d) + 5) % 7 + 1 }
    static func monday(of d: Date) -> Date { add(cal.startOfDay(for: d), 1 - weekday(d)) }

    static let letters = ["L", "Ma", "Me", "J", "V", "S", "D"]
    static let names = ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"]

    private static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter(); f.locale = Locale(identifier: "fr_FR"); f.dateFormat = format; return f
    }
    /// « lun. 3 nov. »
    static let short = formatter("EEE d MMM")
    /// « lundi 3 novembre »
    static let long = formatter("EEEE d MMMM")
}

/// « lun., jeu. » in week order.
func formatDays(_ days: Set<Int>) -> String {
    days.isEmpty ? "Aucun jour" : days.sorted().map { String(Day.names[$0 - 1].prefix(3)) + "." }.joined(separator: ", ")
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
