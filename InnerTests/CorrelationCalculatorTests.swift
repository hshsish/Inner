import XCTest
@testable import Inner

final class CorrelationCalculatorTests: XCTestCase {
    private let sut = CorrelationCalculator()

    func testPerfectPositiveCorrelation() {
        XCTAssertEqual(sut.pearson([1, 2, 3], [2, 4, 6])!, 1, accuracy: 0.000001)
    }

    func testPerfectNegativeCorrelation() {
        XCTAssertEqual(sut.pearson([1, 2, 3], [6, 4, 2])!, -1, accuracy: 0.000001)
    }

    func testReturnsNilForDifferentArrayLengths() {
        XCTAssertNil(sut.pearson([1, 2], [1, 2, 3]))
    }

    func testReturnsNilForConstantSeries() {
        XCTAssertNil(sut.pearson([2, 2, 2], [1, 2, 3]))
    }

    func testFiltersNonFinitePairs() {
        let result = sut.pearson([1, 2, .nan, 4], [2, 4, 6, 8])
        XCTAssertEqual(result!, 1, accuracy: 0.000001)
    }
}
