import XCTest
import UserNotifications
@testable import Verg

/// Regressions found in long-term use (build 49): relit days erased by the
/// next page, deleting today's page wiping a whole run, relights spent twice
/// for one day, and reminders that fired on days already written.
final class LongTermUseTests: XCTestCase {

    private let cal = Calendar.current

    private func daysAgo(_ n: Int, hour: Int = 12) -> Date {
        let day = cal.date(byAdding: .day, value: -n, to: cal.startOfDay(for: Date()))!
        return cal.date(bySettingHour: hour, minute: 0, second: 0, of: day)!
    }

    // MARK: - Relight carries into the next page

    func testWritingAfterRelitYesterday_ContinuesRun() {
        var stats = UserStats(
            daysLit: 12, longestDaysLit: 12, totalSessions: 12,
            lastSessionDate: daysAgo(2),
            relitDates: [cal.startOfDay(for: daysAgo(1))]
        )
        stats.recordSession()
        XCTAssertEqual(stats.daysLit, 13, "A relit yesterday must carry the run, not reset it to 1")
        XCTAssertEqual(stats.longestDaysLit, 13)
    }

    func testWritingAfterUnbridgedGap_StartsAtOne() {
        var stats = UserStats(daysLit: 0, longestDaysLit: 12, totalSessions: 12, lastSessionDate: daysAgo(3))
        stats.recordSession()
        XCTAssertEqual(stats.daysLit, 1)
        XCTAssertEqual(stats.longestDaysLit, 12)
    }

    func testRelitYesterdayButCandleOut_StartsAtOne() {
        // Relit yesterday, then out (daysLit 0) — e.g. subscription lapsed
        // and the gap re-evaluated. Nothing to carry.
        var stats = UserStats(
            daysLit: 0, longestDaysLit: 9, totalSessions: 9,
            lastSessionDate: daysAgo(3),
            relitDates: [cal.startOfDay(for: daysAgo(1))]
        )
        stats.recordSession()
        XCTAssertEqual(stats.daysLit, 1)
    }

    // MARK: - Relight isn't spent twice for one day

    func testEvaluateTwiceSameDay_DoesNotDuplicateRelight() {
        let last = daysAgo(2)
        let first = CandleRelight.evaluate(lastSessionDate: last, daysLit: 8, relitDates: [], isPremium: true)
        XCTAssertFalse(first.candleWentOut)
        XCTAssertEqual(first.relitDates.count, 1)

        let second = CandleRelight.evaluate(lastSessionDate: last, daysLit: first.daysLit, relitDates: first.relitDates, isPremium: true)
        XCTAssertFalse(second.candleWentOut)
        XCTAssertEqual(second.daysLit, 8)
        XCTAssertEqual(second.relitDates.count, 1, "Re-evaluating on a second launch must not append the same day again")
    }

    // MARK: - Deleting today's page

    func testUndoToday_StepsRunBackOne() {
        var stats = UserStats(daysLit: 31, longestDaysLit: 31, totalSessions: 278, lastSessionDate: Date())
        stats.undoToday(newestRemainingPage: daysAgo(1))
        XCTAssertEqual(stats.daysLit, 30, "Deleting today's page must not wipe a 31-day run")
        XCTAssertFalse(stats.hasWrittenToday)
        XCTAssertTrue(stats.wroteYesterday)

        stats.recordSession()
        XCTAssertEqual(stats.daysLit, 31, "Writing again today restores the run")
    }

    func testUndoToday_FirstEverPage_ReadsAsNew() {
        var stats = UserStats(daysLit: 1, longestDaysLit: 1, totalSessions: 1, lastSessionDate: Date())
        stats.undoToday(newestRemainingPage: nil)
        XCTAssertEqual(stats.daysLit, 0)
        XCTAssertEqual(stats.longestDaysLit, 0, "No history: copy should say 'Light your candle', not 'went out'")
    }

    func testUndoToday_NoPageToday_IsNoOp() {
        var stats = UserStats(daysLit: 5, longestDaysLit: 5, totalSessions: 5, lastSessionDate: daysAgo(1))
        stats.undoToday(newestRemainingPage: daysAgo(2))
        XCTAssertEqual(stats.daysLit, 5)
    }

    // MARK: - Reminders

    private func eightPM() -> Date {
        cal.date(bySettingHour: 20, minute: 0, second: 0, of: Date())!
    }

    func testReminders_SkipTodayOnceWritten() {
        let morning = cal.date(bySettingHour: 8, minute: 0, second: 0, of: Date())!
        let written = ReminderService.requests(time: eightPM(), timerDuration: 600, daysLit: 4, hasWrittenToday: true, now: morning)
        let notWritten = ReminderService.requests(time: eightPM(), timerDuration: 600, daysLit: 4, hasWrittenToday: false, now: morning)
        XCTAssertFalse(written.contains { $0.identifier.hasSuffix(".0") })
        XCTAssertTrue(notWritten.contains { $0.identifier.hasSuffix(".0") })
        XCTAssertEqual(notWritten.count, ReminderService.horizonDays)
        XCTAssertEqual(written.count, ReminderService.horizonDays - 1)
    }

    func testReminders_NeverInThePast() {
        let lateNight = cal.date(bySettingHour: 23, minute: 0, second: 0, of: Date())!
        let reqs = ReminderService.requests(time: eightPM(), timerDuration: 600, daysLit: 0, hasWrittenToday: false, now: lateNight)
        XCTAssertFalse(reqs.contains { $0.identifier.hasSuffix(".0") }, "8pm already passed today")
        for req in reqs {
            let next = (req.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()
            XCTAssertNotNil(next)
            XCTAssertGreaterThan(next!, lateNight)
        }
    }

    func testReminderBody_NamesCountOnlyWhenTrue() {
        XCTAssertEqual(ReminderService.body(offset: 0, timerDuration: 600, daysLit: 4, hasWrittenToday: false),
                       "4 days lit. Take 10 minutes to write.")
        XCTAssertEqual(ReminderService.body(offset: 1, timerDuration: 600, daysLit: 4, hasWrittenToday: true),
                       "4 days lit. Take 10 minutes to write.")
        XCTAssertEqual(ReminderService.body(offset: 3, timerDuration: 600, daysLit: 4, hasWrittenToday: true),
                       "Take 10 minutes to write.")
        XCTAssertEqual(ReminderService.body(offset: 0, timerDuration: 60, daysLit: 1, hasWrittenToday: false),
                       "1 day lit. Take 1 minute to write.")
    }
}
