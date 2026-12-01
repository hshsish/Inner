import XCTest
@testable import Inner

final class BaselineCalculatorTests: XCTestCase {
    private let sut = BaselineCalculator()

    func testMedianAndMADForOddSample() throws {
        let values = [60.0, 62.0, 61.0, 100.0, 59.0].enumerated().map {
            (date: Date(timeIntervalSince1970: Double($0.offset)), value: $0.element)
        }

        let result = try XCTUnwrap(sut.calculate(metric: .restingHeartRate, values: values))

        XCTAssertEqual(result.median, 61, accuracy: 0.0001)
        XCTAssertEqual(result.mad, 1, accuracy: 0.0001)
        XCTAssertEqual(result.range.lower, 58.5, accuracy: 0.0001)
        XCTAssertEqual(result.range.upper, 63.5, accuracy: 0.0001)
        XCTAssertEqual(result.sampleCount, 5)
    }

    func testMedianForEvenSample() throws {
        let values = [10.0, 20.0, 30.0, 40.0].enumerated().map {
            (date: Date(timeIntervalSince1970: Double($0.offset)), value: $0.element)
        }
        let result = try XCTUnwrap(sut.calculate(metric: .hrv, values: values))
        XCTAssertEqual(result.median, 25, accuracy: 0.0001)
        XCTAssertEqual(result.mad, 10, accuracy: 0.0001)
    }

    func testIgnoresNonFiniteSamples() throws {
        let values: [(date: Date, value: Double)] = [
            (Date(), 50), (Date(), .nan), (Date(), .infinity), (Date(), 54)
        ]
        let result = try XCTUnwrap(sut.calculate(metric: .heartRate, values: values))
        XCTAssertEqual(result.sampleCount, 2)
        XCTAssertEqual(result.median, 52, accuracy: 0.0001)
    }

    func testReturnsNilWhenNoFiniteSamplesExist() {
        let values: [(date: Date, value: Double)] = [(Date(), .nan), (Date(), .infinity)]
        XCTAssertNil(sut.calculate(metric: .sleep, values: values))
    }
}
