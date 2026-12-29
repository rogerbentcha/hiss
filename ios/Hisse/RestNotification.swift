import UserNotifications

/// Local notification at the end of the rest, so the phone can stay on the bench or locked.
enum RestNotification {
    static let delegate = ForegroundDelegate()

    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    /// Mirrors the rest timer: one pending notification while it runs, none when paused, stopped or over.
    static func sync(_ store: ExerciseStore) {
        let center = UNUserNotificationCenter.current()
        let id = "rest-\(store.exercise.id.rawValue)"
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard let w = store.workout, let endsAt = w.timer.endsAt, w.sessionIndex < store.plan.count else { return }
        let seconds = endsAt / 1000 - Date.now.timeIntervalSince1970
        guard seconds >= 1 else { return }

        let sets = store.plan[w.sessionIndex].sets
        let content = UNMutableNotificationContent()
        content.title = "Repos terminé"
        content.body = w.current < sets.count
            ? "Série \(w.current + 1) sur \(sets.count) : \(formatTarget(sets[w.current], w.current, sets.count)) \(store.exercise.plural)."
            : "C'est reparti."
        content.sound = .default
        center.add(UNNotificationRequest(identifier: id, content: content,
                                         trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)))
    }

    /// Also show it while the app is open (banner + sound), not only in the background.
    final class ForegroundDelegate: NSObject, UNUserNotificationCenterDelegate {
        nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
            [.banner, .sound]
        }
    }
}
