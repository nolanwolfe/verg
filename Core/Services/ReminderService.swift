import Foundation
import UserNotifications

/// The daily writing reminder.
///
/// It used to be one repeating `UNCalendarNotificationTrigger`, scheduled
/// only when the switch in Settings was flipped. That had three problems on
/// long-term use: it fired on days the page was already written (the
/// fastest way to teach someone to turn reminders off), its body froze the
/// timer length from the day it was scheduled, and nothing ever re-armed
/// it — a restore from backup or a revoked-then-restored permission left it
/// silently gone while the switch still read on.
///
/// Now the next two weeks are scheduled as individual one-shot requests and
/// rebuilt every time the app comes to the front and after every page. A day
/// already written is skipped. Two weeks is the runway for someone who stops
/// opening the app; 14 of the 64 pending slots iOS allows.
enum ReminderService {

    static let legacyDailyID = "verg.daily.reminder"
    private static let dailyPrefix = "verg.daily.reminder."
    static let horizonDays = 14

    /// Rebuild the pending reminders from current settings and stats.
    static func reschedule(storage: StorageService = .shared, now: Date = Date()) {
        let settings = storage.settings
        let stats = storage.stats
        let center = UNUserNotificationCenter.current()

        center.getPendingNotificationRequests { pending in
            let stale = pending.map(\.identifier).filter {
                $0 == legacyDailyID || $0.hasPrefix(dailyPrefix)
            }
            center.removePendingNotificationRequests(withIdentifiers: stale)

            guard settings.notificationsEnabled else { return }

            center.getNotificationSettings { auth in
                guard auth.authorizationStatus == .authorized
                        || auth.authorizationStatus == .provisional
                        || auth.authorizationStatus == .ephemeral else { return }

                for request in requests(
                    time: settings.notificationTime,
                    timerDuration: settings.timerDuration,
                    daysLit: stats.daysLit,
                    hasWrittenToday: stats.hasWrittenToday,
                    now: now
                ) {
                    center.add(request)
                }
            }
        }
    }

    /// Pure: the reminders that should be pending. Testable without a
    /// notification center.
    static func requests(
        time: Date,
        timerDuration: TimeInterval,
        daysLit: Int,
        hasWrittenToday: Bool,
        now: Date,
        calendar: Calendar = .current
    ) -> [UNNotificationRequest] {
        let clock = calendar.dateComponents([.hour, .minute], from: time)
        let today = calendar.startOfDay(for: now)
        var result: [UNNotificationRequest] = []

        for offset in 0..<horizonDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let fire = calendar.date(
                    bySettingHour: clock.hour ?? 20, minute: clock.minute ?? 0, second: 0, of: day
                  ),
                  fire > now else { continue }
            if offset == 0 && hasWrittenToday { continue }

            let content = UNMutableNotificationContent()
            content.title = "Begin Writing"
            content.body = body(
                offset: offset,
                timerDuration: timerDuration,
                daysLit: daysLit,
                hasWrittenToday: hasWrittenToday
            )
            content.sound = .default

            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            result.append(UNNotificationRequest(
                identifier: dailyPrefix + String(offset),
                content: content,
                trigger: trigger
            ))
        }
        return result
    }

    /// The candle count is only named when it is certainly still true at
    /// fire time: tonight's reminder before today's page, or tomorrow's
    /// after it. Further out, the run may have ended — a stale number would
    /// be worse than none.
    static func body(offset: Int, timerDuration: TimeInterval, daysLit: Int, hasWrittenToday: Bool) -> String {
        let mins = Int(timerDuration / 60)
        let length = mins > 0
            ? "\(mins) \(mins == 1 ? "minute" : "minutes")"
            : "\(Int(timerDuration)) seconds"
        let countIsLive = daysLit > 0 && ((offset == 0 && !hasWrittenToday) || (offset == 1 && hasWrittenToday))
        if countIsLive {
            return "\(daysLit) \(daysLit == 1 ? "day" : "days") lit. Take \(length) to write."
        }
        return "Take \(length) to write."
    }
}
