import XCTest
@testable import Inner

final class MetricDeviationCalculatorTests: XCTestCase {
    private let sut = MetricDeviationCalculator()

    private func baseline(median: Double = 60, mad: Double = 2, lower: Double = 55, upper: Double = 65) -> BaselineSnapshot {
        BaselineSnapshot(
            id: UUID(), metric: .restingHeartRate, median: median, mad: mad,
            range: BaselineRange(lower: lower, upper: upper), sampleCount: 20,
            status: .established,
            calculationPeriod: DateRange(start: .distantPast, end: .distantFuture),
            calculatedAt: Date(), algorithmVersion: 1
        )
    }

    func testValueInsideRangeIsWithinRange() {
        let result = sut.calculate(metric: .restingHeartRate, currentValue: 61, baseline: baseline())
        XCTAssertEqual(result.status, .withinRange)
        XCTAssertEqual(result.deviationPercent, 1.6666666667, accuracy: 0.0001)
    }

    func testValueAboveRangeIsAboveUsualWhenDifferenceIsNotSignificant() {
        let result = sut.calculate(metric: .restingHeartRate, currentValue: 66, baseline: baseline())
        XCTAssertEqual(result.status, .aboveUsual)
    }

    func testLargeDifferenceIsSignificant() {
        let result = sut.calculate(metric: .restingHeartRate, currentValue: 70, baseline: baseline())
        XCTAssertEqual(result.status, .significantlyDifferent)
    }

    func testZeroMedianAvoidsDivisionByZero() {
        let zeroBaseline = baseline(median: 0, mad: 1, lower: 0, upper: 2)
        let same = sut.calculate(metric: .restingHeartRate, currentValue: 0, baseline: zeroBaseline)
        let different = sut.calculate(metric: .restingHeartRate, currentValue: 3, baseline: zeroBaseline)
        XCTAssertEqual(same.deviationPercent, 0)
        XCTAssertEqual(different.deviationPercent, 100)
    }
}
