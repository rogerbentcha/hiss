import Foundation
import Observation

/// Whole app state, saved as JSON in UserDefaults after every change.
@Observable final class AppStore {
    var programs: [Program] { didSet { save(programs, "programs") } }
    private(set) var logs: [SessionLog] { didSet { save(logs, "logs") } }
    var bodyWeight: Double { didSet { defaults.set(bodyWeight, forKey: "bodyWeight") } }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // First launch: one example program, so the app is never empty.
        programs = Self.load(defaults, "programs") ?? [.example]
        logs = Self.load(defaults, "logs") ?? []
        bodyWeight = defaults.object(forKey: "bodyWeight") as? Double ?? 75
    }

    // MARK: Programs

    func upsert(_ program: Program) {
        if let i = programs.firstIndex(where: { $0.id == program.id }) { programs[i] = program } else { programs.append(program) }
    }

    func delete(_ program: Program) { programs.removeAll { $0.id == program.id } }

    func programs(on weekday: Int) -> [Program] { programs.filter { $0.days.contains(weekday) } }

    // MARK: History

    func add(_ log: SessionLog) { logs.append(log) }
    func delete(_ log: SessionLog) { logs.removeAll { $0.id == log.id } }

    /// Every logged session of one exercise, oldest first.
    func history(of exerciseId: String) -> [(date: Date, sets: [SetLog])] {
        logs.sorted { $0.date < $1.date }.flatMap { log in
            log.exercises.filter { $0.exerciseId == exerciseId && !$0.sets.isEmpty }.map { (log.date, $0.sets) }
        }
    }

    func reset() {
        programs = [.example]
        logs = []
    }

    // MARK: Persistence

    private func save<T: Encodable>(_ value: T?, _ key: String) {
        guard let value, let data = try? JSONEncoder().encode(value) else { return defaults.removeObject(forKey: key) }
        defaults.set(data, forKey: key)
    }

    private static func load<T: Decodable>(_ defaults: UserDefaults, _ key: String) -> T? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
}
