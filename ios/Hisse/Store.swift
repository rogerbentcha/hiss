import Foundation
import Observation

/// One store per exercise (port of use-program.ts + use-workout.ts), persisted in UserDefaults
/// under the web app's localStorage keys, as JSON strings.
@Observable final class ExerciseStore {
    let exercise: Exercise
    let demo: Program
    private(set) var state: StoredState { didSet { save(state, exercise.storageKeys.state) } }
    private(set) var workout: WorkoutProgress? {
        didSet {
            save(workout, exercise.storageKeys.workout)
            RestNotification.sync(self)
        }
    }

    init(_ exercise: Exercise, defaults: UserDefaults = .standard) {
        self.exercise = exercise
        self.defaults = defaults
        demo = exercise.createDemo()
        state = Self.load(defaults, exercise.storageKeys.state) ?? StoredState()
        workout = Self.load(defaults, exercise.storageKeys.workout)
    }

    private let defaults: UserDefaults

    var program: Program? { state.program }
    var displayProgram: Program { state.program ?? demo }
    var plan: [SessionPlan] { exercise.buildPlan(displayProgram.max) }
    var isDemo: Bool { state.program == nil }
    var availability: Availability { Availability(program: displayProgram, plan: plan) }

    /// Starts a new cycle from a tested max (the old one is archived).
    func startCycle(max: Int) {
        let prev = state
        // A cycle without any session (e.g. going back in onboarding) is not archived.
        let history = (prev.program?.done.isEmpty == false) ? prev.history + [prev.program!] : prev.history
        state = StoredState(program: Program(max: exercise.clamp(max), start: Day.iso(Day.today), done: []), history: history)
        workout = nil
    }

    func completeSession(reps: [Int]) {
        guard var p = state.program, p.done.count < exercise.buildPlan(p.max).count else { return }
        p.done.append(CompletedSession(reps: reps.map(exercise.clamp), date: Day.iso(.now)))
        state.program = p
        workout = nil
    }

    /// Validates without tracking the remaining sessions up to the `count`-th included.
    func markSessionsDone(count: Int) {
        guard var p = state.program else { return }
        let target = min(count, exercise.buildPlan(p.max).count)
        guard p.done.count < target else { return }
        let date = Day.iso(.now)
        p.done += (p.done.count..<target).map { _ in CompletedSession(reps: [], date: date, skipped: true) }
        state.program = p
        workout = nil
    }

    func undoSkippedSession() {
        guard var p = state.program, p.done.last?.skipped == true else { return }
        p.done.removeLast()
        state.program = p
    }

    func reset() {
        state = StoredState()
        workout = nil
    }

    // MARK: Workout (needs a real program)

    var sessionIndex: Int { min(displayProgram.done.count, plan.count - 1) }
    var session: SessionPlan { plan[sessionIndex] }

    var progress: WorkoutProgress {
        if let w = workout, w.sessionIndex == sessionIndex, w.programStart == displayProgram.start { return w }
        return WorkoutProgress(sessionIndex: sessionIndex, programStart: displayProgram.start, current: 0,
                               reps: Array(repeating: nil, count: session.sets.count), value: session.sets[0], timer: .idle)
    }

    private func update(_ patch: (inout WorkoutProgress) -> Void) {
        var p = progress
        patch(&p)
        workout = p
    }

    private static func nowMs(_ now: Date = .now) -> Double { now.timeIntervalSince1970 * 1000 }

    /// `left` stores the duration at (re)start: upper bound while `now` lags.
    static func remaining(_ t: RestTimerState, at now: Date = .now) -> Int {
        guard let endsAt = t.endsAt else { return t.left }
        return max(0, min(t.left, Int(((endsAt - nowMs(now)) / 1000).rounded(.up))))
    }

    private func start(_ seconds: Int) -> RestTimerState { RestTimerState(left: seconds, endsAt: Self.nowMs() + Double(seconds) * 1000) }

    func togglePause() {
        update { p in
            let rem = Self.remaining(p.timer)
            if rem <= 0 { p.timer = start(session.rest); return }
            p.timer = p.timer.endsAt != nil ? RestTimerState(left: rem, endsAt: nil) : start(rem)
        }
    }

    func skipRest() { update { $0.timer = .idle } }

    func adjustRest(_ delta: Int, forceRun: Bool = false) {
        update { p in
            let rem = max(0, Self.remaining(p.timer) + delta)
            if rem == 0 { p.timer = .idle; return }
            p.timer = p.timer.endsAt != nil || forceRun ? start(rem) : RestTimerState(left: rem, endsAt: nil)
        }
    }

    func setValue(_ v: Int) { update { $0.value = exercise.clamp(v) } }

    func validateSet() {
        let plan = session.sets
        guard progress.current < plan.count, Self.remaining(progress.timer) == 0 else { return }
        update { p in
            p.reps[p.current] = p.value
            p.current += 1
            if p.current < plan.count {
                p.value = plan[p.current]
                p.timer = start(session.rest)
            }
        }
    }

    // MARK: Persistence

    private func save<T: Encodable>(_ value: T?, _ key: String) {
        guard let value, let data = try? JSONEncoder().encode(value) else { return defaults.removeObject(forKey: key) }
        defaults.set(String(decoding: data, as: UTF8.self), forKey: key)
    }

    private static func load<T: Decodable>(_ defaults: UserDefaults, _ key: String) -> T? {
        guard let raw = defaults.string(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: Data(raw.utf8))
    }
}

enum AppTab: Hashable { case home, stats, calendar, settings }

@Observable final class AppModel {
    let tractions = ExerciseStore(.tractions)
    let pompes = ExerciseStore(.pompes)
    var tab = AppTab.home
    var homePath: [Route] = []
    var settingsPath: [Route] = []
    /// Program shown in every tab; switching it resets the stacks.
    var exercise: ExerciseId {
        didSet {
            UserDefaults.standard.set(exercise.rawValue, forKey: "hisse:exercise")
            homePath = []
            settingsPath = []
        }
    }

    init() {
        exercise = UserDefaults.standard.string(forKey: "hisse:exercise").flatMap(ExerciseId.init) ?? .tractions
    }

    subscript(id: ExerciseId) -> ExerciseStore { id == .tractions ? tractions : pompes }
    var store: ExerciseStore { self[exercise] }

    /// Pushes on the stack of the visible tab (only Accueil and Réglages have one).
    func push(_ route: Route) {
        if tab == .settings { settingsPath.append(route) } else { tab = .home; homePath.append(route) }
    }

    /// Tab bar hidden on focused pages: onboarding, test, session detail and workout.
    var showsTabBar: Bool {
        let path = tab == .home ? homePath : tab == .settings ? settingsPath : []
        switch path.last {
        case nil, .rules, .data: return true
        default: return false
        }
    }

    /// Back to Accueil, at its root (after onboarding, a test or a workout).
    func showHome() {
        tab = .home
        homePath = []
        settingsPath = []
    }
}

enum Route: Hashable {
    case welcome(ExerciseId), max(ExerciseId), config(ExerciseId), session(ExerciseId, Int), workout(ExerciseId), rules(ExerciseId), data(ExerciseId)

    var exercise: ExerciseId {
        switch self {
        case .welcome(let id), .max(let id), .config(let id), .session(let id, _), .workout(let id), .rules(let id), .data(let id): id
        }
    }
}

extension ExerciseStore {
    /// At least one set validated in the next session: the button says « Reprendre ».
    var workoutInProgress: Bool { !isDemo && progress.reps.contains { $0 != nil } }

    /// « Commencer » or « Niveau 04 · 1/6 séances ».
    var statusText: String {
        guard let p = program else { return "Commencer" }
        return "Niveau \(exercise.level(for: p.max).label) · \(min(p.done.count, plan.count))/\(plan.count) séances"
    }
}
