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

    private final class Clock {
        var date = Date(timeIntervalSince1970: 1_800_000_000)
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
        lock = AppLockService(defaults: defaults, now: { clock.date })
        XCTAssertTrue(lock.setCode("1234", style: .fourDigit))
    }

    override func tearDown() async throws {
        lock.disable()
        defaults.removePersistentDomain(forName: suiteName)
    }

    private func miss(_ times: Int) {
        for _ in 0..<times { XCTAssertFalse(lock.verify("0000")) }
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
        clock.date += 31
        XCTAssertNil(lock.remainingLockout())
        XCTAssertTrue(lock.verify("1234"))
        XCTAssertEqual(lock.failedAttempts, 0)
        XCTAssertNil(lock.remainingLockout())
    }

    func testWaitsEscalate() {
        miss(5)
        clock.date += 31
        miss(1)
        XCTAssertEqual(lock.remainingLockout(), 60)
        clock.date += 61
        miss(1)
        XCTAssertEqual(lock.remainingLockout(), 300)
    }

    func testWaitSurvivesARelaunch() {
        miss(5)
        let clock = self.clock!
        let relaunched = AppLockService(defaults: defaults, now: { clock.date })
        XCTAssertEqual(relaunched.remainingLockout(), 30)
        XCTAssertFalse(relaunched.verify("1234"))
    }

    func testClockMovedBack_DoesNotStretchTheWait() {
        miss(5)
        clock.date -= 60 * 60 * 24 * 365
        XCTAssertEqual(lock.remainingLockout(), 30)
    }

    func testDisableAndNewCode_ClearTheCount() {
        miss(5)
        lock.disable()
        XCTAssertNil(lock.remainingLockout())
        XCTAssertTrue(lock.setCode("1234", style: .fourDigit))
        XCTAssertEqual(lock.failedAttempts, 0)
    }

    func testMessage_RoundsUpAndNeverSaysZero() {
        XCTAssertEqual(AppLockService.lockoutMessage(0.2), "Too many tries. Try again in 1 second.")
        XCTAssertEqual(AppLockService.lockoutMessage(30), "Too many tries. Try again in 30 seconds.")
        XCTAssertEqual(AppLockService.lockoutMessage(61), "Too many tries. Try again in 2 minutes.")
        XCTAssertEqual(AppLockService.lockoutMessage(3600), "Too many tries. Try again in 60 minutes.")
    }
}
