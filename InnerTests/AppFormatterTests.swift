import XCTest
@testable import Inner

final class AppFormatterTests: XCTestCase {
    func testDurationFormatsHoursAndMinutes() {
        XCTAssertEqual(AppFormatter.duration(3_661), "1h 1m")
    }

    func testDurationFormatsMinutesWhenLessThanHour() {
        XCTAssertEqual(AppFormatter.duration(1_799), "29m")
    }

    func testNegativeDurationIsClampedToZero() {
        XCTAssertEqual(AppFormatter.duration(-120), "0m")
    }

    func testPercentageAddsPercentSign() {
        XCTAssertTrue(AppFormatter.percentage(12.5, maximumFractionDigits: 1).hasSuffix("%"))
    }
}
