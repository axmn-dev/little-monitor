import XCTest
@testable import LittleMonitor
final class MetricsTests: XCTestCase {
    func testCPUUsesIntervalRatherThanLifetime() {
        XCTAssertEqual(cpuPercent(previous: [100, 100, 100, 0], current: [120, 110, 170, 0])!, 30, accuracy: 0.001)
        XCTAssertNil(cpuPercent(previous: [], current: [1, 2, 3, 4]))
        XCTAssertNil(cpuPercent(previous: [1, 2, 3, 4], current: [1, 2, 3, 4]))
    }
    func testCounterWraparound() {
        XCTAssertEqual(cpuPercent(previous: [UInt32.max - 9, 0, 0, 0], current: [10, 0, 20, 0])!, 50, accuracy: 0.001)
    }
    func testUnknownIsNotZero() {
        XCTAssertEqual(percent(nil), "—")
        XCTAssertNil(Snapshot().diskPercent)
        XCTAssertNil(Snapshot().memoryPercent)
    }
    func testLiveReaders() {
        let reader = MetricsReader()
        _ = reader.sample()
        Thread.sleep(forTimeInterval: 0.2)
        let s = reader.sample()
        XCTAssertNotNil(s.cpu)
        XCTAssertTrue(s.memoryValid)
        XCTAssertTrue(s.diskValid)
        XCTAssertLessThanOrEqual(s.memoryUsed, s.memoryTotal)
        XCTAssertGreaterThan(s.diskTotal, 0)
        XCTAssertLessThanOrEqual(s.diskFree, s.diskTotal)
    }
    func testModesReturnToAll() {
        var mode = DisplayMode.all
        for _ in 0..<DisplayMode.allCases.count { mode = mode.next }
        XCTAssertEqual(mode, .all)
    }
}
