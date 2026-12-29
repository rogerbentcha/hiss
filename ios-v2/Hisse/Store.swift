import Foundation
import Observation

/// Whole app state, saved as JSON in UserDefaults after every change.
@Observable final class AppStore {
    var programs: [Program] { didSet { save(programs, "programs") } }
    var activeProgramId: UUID? { didSet { save(activeProgramId, "activeProgram") } }
    private(set) var logs: [SessionLog] { didSet { save(logs, "logs") } }
    var bodyWeight: Double { didSet { defaults.set(bodyWeight, forKey: "bodyWeight") } }
    /// Nil until the onboarding is done (and again after a reset).
    var profile: Profile? { didSet { save(profile, "profile") } }
    /// The workout in progress, if any.
    private(set) var active: ActiveWorkout? {
        didSet {
            save(active, "active")
            RestNotification.sync(active)
        }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // First launch: one example program, so the app is never empty.
        programs = Self.load(defaults, "programs") ?? [.example]
        activeProgramId = Self.load(defaults, "activeProgram")
        logs = Self.load(defaults, "logs") ?? []
        bodyWeight = defaults.object(forKey: "bodyWeight") as? Double ?? 75
        profile = Self.load(defaults, "profile")
        active = Self.load(defaults, "active")
    }

    // MARK: Programs

    func upsert(_ program: Program) {
        if let i = programs.firstIndex(where: { $0.id == program.id }) { programs[i] = program } else { programs.append(program) }
    }

    func delete(_ program: Program) { programs.removeAll { $0.id == program.id } }

    /// The chosen program, else the first one (so deleting the active one never leaves the home screen empty).
    var activeProgram: Program? { programs.first { $0.id == activeProgramId } ?? programs.first }

    // MARK: History

    func add(_ log: SessionLog) { logs.append(log) }
    func delete(_ log: SessionLog) { logs.removeAll { $0.id == log.id } }

    /// Every logged session of one exercise, oldest first.
    func history(of exerciseId: String) -> [(date: Date, sets: [SetLog])] {
        logs.sorted { $0.date < $1.date }.flatMap { log in
            log.exercises.filter { $0.exerciseId == exerciseId && !$0.sets.isEmpty }.map { (log.date, $0.sets) }
        }
    }

    /// Load of the last set ever logged for this exercise, to pre-fill the next one.
    func lastKg(_ exerciseId: String) -> Double { history(of: exerciseId).last?.sets.last?.kg ?? 0 }

    func reset() {
        programs = [.example]
        activeProgramId = nil
        logs = []
        active = nil
        bodyWeight = 75
        profile = nil // back to the onboarding
    }

    // MARK: Workout

    func start(_ workout: Workout, of program: Program) {
        guard let first = workout.entries.first else { return }
        active = ActiveWorkout(programName: program.name, workout: workout, done: workout.entries.map { _ in [] },
                               reps: first.reps, kg: lastKg(first.exerciseId))
    }

    func setReps(_ reps: Int) { active?.reps = max(0, min(999, reps)) }
    func setKg(_ kg: Double) { active?.kg = max(-200, min(500, kg)) }

    /// Logs the current set, then starts the rest (also between two exercises).
    func validateSet() {
        guard var w = active, let entry = w.current, w.timer.remaining() == 0 else { return }
        w.done[w.entry].append(SetLog(reps: w.reps, kg: w.kg))
        if w.done[w.entry].count >= entry.sets {
            w.entry += 1
            if let next = w.current {
                w.reps = next.reps
                w.kg = lastKg(next.exerciseId)
            }
        } else {
            w.reps = entry.reps
        }
        w.timer = w.isFinished ? .idle : .start(entry.rest)
        active = w
    }

    func togglePause() {
        guard var w = active else { return }
        let left = w.timer.remaining()
        if left <= 0 { w.timer = .start(w.current?.rest ?? 60) }
        else { w.timer = w.timer.endsAt != nil ? RestTimerState(left: left, endsAt: nil) : .start(left) }
        active = w
    }

    func skipRest() { active?.timer = .idle }

    func adjustRest(_ delta: Int) {
        guard var w = active else { return }
        let left = max(0, w.timer.remaining() + delta)
        w.timer = left == 0 ? .idle : w.timer.endsAt != nil || delta > 0 ? .start(left) : RestTimerState(left: left, endsAt: nil)
        active = w
    }

    /// Saves what was done (nothing if no set was validated) and closes the workout.
    func finishWorkout() {
        guard let w = active else { return }
        if w.setCount > 0 {
            let exercises = zip(w.workout.entries, w.done).filter { !$1.isEmpty }.map { ExerciseLog(exerciseId: $0.exerciseId, sets: $1) }
            add(SessionLog(date: w.started, programName: w.programName, workoutName: w.workout.name, exercises: exercises))
        }
        active = nil
    }

    func cancelWorkout() { active = nil }

    // MARK: Persistence

    private func save<T: Encodable>(_ value: T?, _ key: String) {
        guard let value, let data = try? JSONEncoder().encode(value) else { return defaults.removeObject(forKey: key) }
        defaults.set(data, forKey: key)
    }

    private static func load<T: Decodable>(_ defaults: UserDefaults, _ key: String) -> T? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
}
