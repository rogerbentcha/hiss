import UserNotifications

/// Local notification at the end of the rest, so the phone can stay on the bench or locked.
enum RestNotification {
    static let delegate = ForegroundDelegate()
    private static let id = "rest"

    static func requestPermission() async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    /// Mirrors the rest timer: one pending notification while it runs, none when paused, stopped or over.
    static func sync(_ w: ActiveWorkout?) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        guard let w, let endsAt = w.timer.endsAt, let entry = w.current else { return }
        let seconds = endsAt.timeIntervalSinceNow
        guard seconds >= 1 else { return }

        let content = UNMutableNotificationContent()
        content.title = "Repos terminé"
        content.body = "\(entry.exercise?.name ?? "Exercice") : série \(w.done[w.entry].count + 1) sur \(entry.sets), \(entry.reps) reps."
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
