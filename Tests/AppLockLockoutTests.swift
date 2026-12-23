import XCTest
@testable import Verg

/// Wrong-guess lockout on the app lock. A four-digit code with unlimited
/// tries is 10,000 taps from open; these pin the escalating wait that stops
/// that, and that the owner is never stuck behind it.
///
/// Runs against a throwaway UserDefaults suite and a clock the test moves by
/// hand. The code itself still goes to the Keychain, the same item the app
/// uses, so every test turns the lock off again when it finishes.
@MainActor
final class AppLockLockoutTests: XCTestCase {

    /// Both clocks the lock reads. `advance` is real time passing — both
    /// move. Setting `date` alone is someone changing the date in Settings;
    /// setting `uptime` back is a restart.
    private final class Clock {
        var date = Date(timeIntervalSince1970: 1_800_000_000)
        var uptime: TimeInterval = 50_000
        func advance(_ seconds: TimeInterval) {
            date += seconds
            uptime += seconds
        }
    }

    private var suiteName: String!
    private var defaults: UserDefaults!
    private var clock: Clock!
    private var lock: AppLockService!

    override func setUp() async throws {
        suiteName = "AppLockLockoutTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
        clock = Clock()
        let clock = self.clock!
        lock = AppLockService(defaults: defaults, now: { clock.date }, uptime: { clock.uptime })
        XCTAssertTrue(lock.setCode("1234", style: .fourDigit))
    }

    override func tearDown() async throws {
        lock.disable()
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func miss(_ times: Int) {
        for _ in 0..<times { XCTAssertFalse(lock.verify("0000")) }
    }

    /// Wrong guesses until `failures` have counted, sitting out each wait in
    /// between — a try during a wait is refused without counting.
    private func missUntil(failures: Int) {
        while lock.failedAttempts < failures {
            if let wait = lock.remainingLockout() { clock.advance(wait + 1) }
            XCTAssertFalse(lock.verify("0000"))
        }
    }

    func testSchedule_MatchesTheIPhonePasscodeEscalation() {
        XCTAssertEqual(AppLockService.lockoutDuration(afterFailures: 4), 0)
        XCTAssertEqual(AppLockService.lockoutDuration(afterFailures: 5), 30)
        XCTAssertEqual(AppLockService.lockoutDuration(afterFailures: 6), 60)
        XCTAssertEqual(AppLockService.lockoutDuration(afterFailures: 7), 300)
        XCTAssertEqual(AppLockService.lockoutDuration(afterFailures: 8), 900)
        XCTAssertEqual(AppLockService.lockoutDuration(afterFailures: 9), 3600)
        XCTAssertEqual(AppLockService.lockoutDuration(afterFailures: 40), 3600)
    }

    func testFourMisses_NoWait() {
        miss(4)
        XCTAssertNil(lock.remainingLockout())
        XCTAssertTrue(lock.verify("1234"))
    }

    func testFifthMiss_StartsThirtySecondWait() {
        miss(5)
        XCTAssertEqual(lock.remainingLockout(), 30)
    }

    func testRightCode_RefusedDuringWait_AndNotCountedAsAMiss() {
        miss(5)
        XCTAssertFalse(lock.verify("1234"), "A right guess during a wait must not open the lock")
        XCTAssertEqual(lock.failedAttempts, 5, "A refused try during a wait is not a guess")
    }

    func testAfterWait_RightCodeOpensAndClearsTheCount() {
        miss(5)
        clock.advance(31)
        XCTAssertNil(lock.remainingLockout())
        XCTAssertTrue(lock.verify("1234"))
        XCTAssertEqual(lock.failedAttempts, 0)
        XCTAssertNil(lock.remainingLockout())
    }

    func testWaitsEscalate() {
        miss(5)
        clock.advance(31)
        miss(1)
        XCTAssertEqual(lock.remainingLockout(), 60)
        clock.advance(61)
        miss(1)
        XCTAssertEqual(lock.remainingLockout(), 300)
    }

    func testWaitSurvivesARelaunch() {
        miss(5)
        let clock = self.clock!
        let relaunched = AppLockService(defaults: defaults, now: { clock.date }, uptime: { clock.uptime })
        XCTAssertEqual(relaunched.remainingLockout(), 30)
        XCTAssertFalse(relaunched.verify("1234"))
    }

    func testDateMovedForward_DoesNotEndTheWait() {
        miss(5)
        clock.date += 60 * 60 * 24 * 365
        XCTAssertEqual(lock.remainingLockout(), 30, "Changing the date in Settings skipped the wait")
        XCTAssertFalse(lock.verify("1234"))
    }

    func testDateMovedBack_DoesNotStretchTheWait() {
        miss(5)
        clock.date -= 60 * 60 * 24 * 365
        XCTAssertEqual(lock.remainingLockout(), 30)
        clock.advance(31)
        XCTAssertTrue(lock.verify("1234"))
    }

    func testRestart_WallClockCoversTheGap() {
        missUntil(failures: 9)        // an hour's wait
        clock.date += 20 * 60         // twenty minutes off…
        clock.uptime = 15             // …and the phone restarted
        XCTAssertEqual(lock.remainingLockout(), 40 * 60)
        clock.advance(60)             // and back on uptime from here
        XCTAssertEqual(lock.remainingLockout(), 39 * 60)
    }

    func testRestart_DateMovedBack_NeverLongerThanTheStep() {
        miss(5)
        clock.date -= 60 * 60 * 24
        clock.uptime = 15
        XCTAssertEqual(lock.remainingLockout(), 30)
        clock.advance(31)
        XCTAssertNil(lock.remainingLockout())
    }

    func testWarning_OnlyWhenAWaitIsClose() {
        miss(2)
        XCTAssertNil(lock.triesBeforeWait)
        miss(1)
        XCTAssertEqual(lock.triesBeforeWait, 2)
        miss(1)
        XCTAssertEqual(lock.triesBeforeWait, 1)
        miss(1)
        XCTAssertNil(lock.triesBeforeWait, "No countdown of tries once the waits have started")
    }

    func testDisableAndNewCode_ClearTheCount() {
        miss(5)
        lock.disable()
        XCTAssertNil(lock.remainingLockout())
        XCTAssertTrue(lock.setCode("1234", style: .fourDigit))
        XCTAssertEqual(lock.failedAttempts, 0)
    }

    func testCountdown() {
        XCTAssertEqual(AppLockService.lockoutCountdown(0.2), "0:01")
        XCTAssertEqual(AppLockService.lockoutCountdown(28), "0:28")
        XCTAssertEqual(AppLockService.lockoutCountdown(845), "14:05")
        XCTAssertEqual(AppLockService.lockoutCountdown(3600), "60:00")
    }

    func testMessage_RoundsUpAndNeverSaysZero() {
        XCTAssertEqual(AppLockService.lockoutMessage(0), "Too many tries. Try again in 1 second.")
        XCTAssertEqual(AppLockService.lockoutMessage(0.2), "Too many tries. Try again in 1 second.")
        XCTAssertEqual(AppLockService.lockoutMessage(30), "Too many tries. Try again in 30 seconds.")
        XCTAssertEqual(AppLockService.lockoutMessage(61), "Too many tries. Try again in 2 minutes.")
        XCTAssertEqual(AppLockService.lockoutMessage(3600), "Too many tries. Try again in 60 minutes.")
    }
}
