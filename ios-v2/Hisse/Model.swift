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
    /// Same icon for every exercise.
    var symbol: String { "dumbbell.fill" }
    let primary: [Muscle]
    let secondary: [Muscle]
    let steps: [String]
    /// The body is the load: logged kg are added on top (0 kg = bodyweight only).
    let bodyweight: Bool

    static let catalog: [Exercise] = [
        .tractions, .tractionsSupination, .pompes, .dips, .rowingInverse, .squats, .fentes,
        .developpeCouche, .developpeMilitaire, .rowingBarre, .squatBarre, .souleveDeTerre, .curl,
    ]
    static func find(_ id: String) -> Exercise? { catalog.first { $0.id == id } }

    static let tractions = Exercise(
        id: "tractions", name: "Tractions",
        primary: [.lats], secondary: [.biceps, .trapezius],
        steps: [
            "Saisis la barre paumes vers l'avant, mains un peu plus écartées que les épaules.",
            "Pars bras tendus, épaules engagées, corps gainé.",
            "Tire en ramenant les coudes vers les hanches jusqu'à passer le menton au-dessus de la barre. Expire en montant.",
            "Redescends lentement jusqu'à avoir les bras tendus. Inspire en descendant.",
        ],
        bodyweight: true)

    static let pompes = Exercise(
        id: "pompes", name: "Pompes",
        primary: [.chest], secondary: [.shoulders, .triceps],
        steps: [
            "Mains au sol, un peu plus écartées que les épaules, bras tendus.",
            "Corps gainé et aligné des épaules aux chevilles.",
            "Descends jusqu'à frôler le sol avec la poitrine, coudes à environ 45°. Inspire en descendant.",
            "Pousse pour revenir bras tendus. Expire en montant.",
        ],
        bodyweight: true)

    // free-exercise-db ids in comments; its « middle back » and « traps » map to .trapezius,
    // « forearms » and « lower back » have no drawing and are left out.

    // Chin-Up
    static let tractionsSupination = Exercise(
        id: "tractions-supination", name: "Tractions supination",
        primary: [.lats], secondary: [.biceps, .trapezius],
        steps: [
            "Saisis la barre paumes vers toi, mains un peu moins écartées que les épaules.",
            "Pars bras tendus, buste droit, poitrine sortie.",
            "Tire jusqu'à amener la tête au niveau de la barre, coudes près du corps. Expire en montant.",
            "Marque une seconde en haut, puis redescends lentement bras tendus. Inspire en descendant.",
        ],
        bodyweight: true)

    // Dips_-_Triceps_Version
    static let dips = Exercise(
        id: "dips", name: "Dips",
        primary: [.triceps], secondary: [.chest, .shoulders],
        steps: [
            "En appui sur les barres parallèles, bras presque tendus.",
            "Garde le buste droit et les coudes près du corps.",
            "Descends lentement jusqu'à former un angle de 90° au coude. Inspire en descendant.",
            "Pousse avec les triceps pour revenir en haut. Expire en montant.",
        ],
        bodyweight: true)

    // Inverted_Row
    static let rowingInverse = Exercise(
        id: "rowing-inverse", name: "Rowing inversé",
        primary: [.trapezius], secondary: [.lats],
        steps: [
            "Place une barre à hauteur de taille, saisis-la mains plus écartées que les épaules.",
            "Suspends-toi dessous, corps droit, talons au sol, bras tendus.",
            "Tire la poitrine vers la barre en serrant les omoplates. Expire en montant.",
            "Marque une pause en haut, puis redescends bras tendus. Inspire en descendant.",
        ],
        bodyweight: true)

    // Bodyweight_Squat
    static let squats = Exercise(
        id: "squats", name: "Squats",
        primary: [.quads], secondary: [.glutes, .hamstrings],
        steps: [
            "Debout, pieds écartés à la largeur des épaules, mains derrière la tête.",
            "Plie genoux et hanches en reculant les fesses. Inspire en descendant.",
            "Descends aussi bas que possible, tête et poitrine hautes, genoux poussés vers l'extérieur.",
            "Remonte jusqu'à la position de départ. Expire en montant.",
        ],
        bodyweight: true)

    // Bodyweight_Walking_Lunge
    static let fentes = Exercise(
        id: "fentes", name: "Fentes",
        primary: [.quads], secondary: [.calves, .glutes, .hamstrings],
        steps: [
            "Debout, pieds écartés à la largeur des épaules, mains sur les hanches.",
            "Fais un grand pas en avant et descends jusqu'à ce que le genou arrière frôle le sol. Buste droit, genou avant au-dessus du pied.",
            "Pousse sur le talon avant pour remonter.",
            "Ramène le pied arrière vers l'avant et enchaîne sur l'autre jambe.",
        ],
        bodyweight: true)

    // Barbell_Bench_Press_-_Medium_Grip
    static let developpeCouche = Exercise(
        id: "developpe-couche", name: "Développé couché",
        primary: [.chest], secondary: [.shoulders, .triceps],
        steps: [
            "Allongé sur un banc plat, saisis la barre mains moyennement écartées et sors-la du support, bras tendus.",
            "Descends lentement la barre jusqu'au milieu de la poitrine. Inspire en descendant.",
            "Après une courte pause, pousse la barre jusqu'à bras tendus. Expire en montant.",
            "Descends environ deux fois plus lentement que tu ne montes. Repose la barre sur le support à la fin.",
        ],
        bodyweight: false)

    // Standing_Military_Press
    static let developpeMilitaire = Exercise(
        id: "developpe-militaire", name: "Développé militaire",
        primary: [.shoulders], secondary: [.triceps],
        steps: [
            "Prends la barre au support à hauteur de poitrine, paumes vers l'avant, mains plus écartées que les épaules.",
            "Pose-la sur les clavicules, recule d'un pas, pieds à la largeur des épaules.",
            "Pousse la barre au-dessus de la tête jusqu'à bras tendus. Expire en montant.",
            "Redescends lentement jusqu'aux clavicules. Inspire en descendant.",
        ],
        bodyweight: false)

    // Bent_Over_Barbell_Row
    static let rowingBarre = Exercise(
        id: "rowing-barre", name: "Rowing barre",
        primary: [.trapezius], secondary: [.biceps, .lats, .shoulders],
        steps: [
            "Barre en main paumes vers le bas, genoux légèrement fléchis, penche le buste presque parallèle au sol, dos droit, tête haute.",
            "Laisse pendre la barre bras tendus devant toi.",
            "Tire la barre vers toi, coudes près du corps, et serre le dos en haut. Expire en montant.",
            "Redescends lentement bras tendus. Inspire en descendant.",
        ],
        bodyweight: false)

    // Barbell_Full_Squat
    static let squatBarre = Exercise(
        id: "squat-barre", name: "Squat barre",
        primary: [.quads], secondary: [.calves, .glutes, .hamstrings],
        steps: [
            "Barre sur le support un peu sous les épaules : passe dessous et pose-la sur le haut du dos.",
            "Sors-la du support, recule, pieds à la largeur des épaules, pointes légèrement ouvertes, dos droit, tête haute.",
            "Plie genoux et hanches jusqu'à ce que les cuisses touchent les mollets. Inspire en descendant.",
            "Pousse le sol avec les talons pour remonter. Expire en montant.",
        ],
        bodyweight: false)

    // Barbell_Deadlift
    static let souleveDeTerre = Exercise(
        id: "souleve-de-terre", name: "Soulevé de terre",
        primary: [.glutes, .hamstrings, .quads], secondary: [.calves, .lats, .trapezius],
        steps: [
            "Debout face à la barre chargée.",
            "Dos le plus droit possible, plie les genoux, penche-toi et saisis la barre paumes vers toi, mains à la largeur des épaules.",
            "Pousse sur les jambes en redressant le buste. Expire en montant. En haut, poitrine sortie, omoplates serrées.",
            "Redescends en pliant les genoux et en penchant le buste, dos droit, jusqu'à poser la barre au sol.",
        ],
        bodyweight: false)

    // Dumbbell_Bicep_Curl
    static let curl = Exercise(
        id: "curl", name: "Curl haltères",
        primary: [.biceps], secondary: [],
        steps: [
            "Debout, un haltère dans chaque main, bras tendus, coudes près du corps, paumes vers l'avant.",
            "Sans bouger le haut des bras, monte les haltères jusqu'aux épaules. Expire en montant.",
            "Marque une courte pause en serrant les biceps.",
            "Redescends lentement. Inspire en descendant.",
        ],
        bodyweight: false)
}

// MARK: - Programs

/// One exercise in a séance, with its fixed targets.
struct ProgramEntry: Codable, Hashable, Identifiable {
    var id = UUID()
    var exerciseId: String
    var sets = 3
    var reps = 8
    /// Seconds between two sets.
    var rest = 90

    var exercise: Exercise? { Exercise.find(exerciseId) }
}

/// A séance: exercises done on one fixed weekday.
struct Workout: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    /// 1 = lundi … 7 = dimanche.
    var day = 1
    var entries: [ProgramEntry] = []
}

/// One or more séances; only the active program shows on the home screen.
struct Program: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String
    var workouts: [Workout] = []

    func workouts(on weekday: Int) -> [Workout] { workouts.filter { $0.day == weekday && !$0.entries.isEmpty } }

    static let example = Program(name: "Mon programme", workouts: [
        Workout(name: "Haut du corps", day: 1, entries: [
            ProgramEntry(exerciseId: "tractions", sets: 4, reps: 6, rest: 120),
            ProgramEntry(exerciseId: "pompes", sets: 3, reps: 12, rest: 90),
        ]),
        Workout(name: "Bas du corps", day: 4, entries: [
            ProgramEntry(exerciseId: "squats", sets: 3, reps: 15, rest: 90),
            ProgramEntry(exerciseId: "fentes", sets: 3, reps: 10, rest: 90),
        ]),
    ])
}

// MARK: - Profile

/// Answers from the onboarding. Body weight lives in `AppStore.bodyWeight` (also used by the estimated max).
struct Profile: Codable, Hashable {
    enum Civility: String, Codable, CaseIterable { case madame, monsieur, unspecified }
    enum Goal: String, Codable, CaseIterable { case gain, lose }

    var civility = Civility.unspecified
    var firstName = ""
    var age = 30
    var goal = Goal.gain
    var workoutsPerWeek = 3
}

extension Profile.Civility {
    var label: String {
        switch self { case .madame: "Madame"; case .monsieur: "Monsieur"; case .unspecified: "Ne pas préciser" }
    }
}

extension Profile.Goal {
    var label: String { self == .gain ? "Prendre du poids" : "Perdre du poids" }
    var symbol: String { self == .gain ? "arrow.up.right" : "arrow.down.right" }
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
    /// Optional so logs saved before séances existed still load.
    var workoutName: String?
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
    var programName: String
    var workout: Workout
    var started = Date.now
    /// Index in `workout.entries`.
    var entry = 0
    /// Sets done so far, one list per entry.
    var done: [[SetLog]]
    var reps: Int
    var kg: Double
    var timer = RestTimerState.idle

    var current: ProgramEntry? { workout.entries.indices.contains(entry) ? workout.entries[entry] : nil }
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

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
