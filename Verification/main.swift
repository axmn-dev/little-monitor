import Foundation
func check(_ ok: @autoclosure () -> Bool, _ label: String) { precondition(ok(), label); print("PASS: " + label) }
check(abs(cpuPercent(previous: [100,100,100,0], current: [120,110,170,0])! - 30) < 0.001, "CPU interval accounting")
check(abs(cpuPercent(previous: [UInt32.max - 9,0,0,0], current: [10,0,20,0])! - 50) < 0.001, "CPU counter wraparound")
check(cpuPercent(previous: [], current: [1,2,3,4]) == nil, "First sample unavailable")
check(percent(nil) == "—", "Unavailable is not zero")
check(Snapshot().memoryPercent == nil && Snapshot().diskPercent == nil, "Invalid capacity unavailable")
var mode = DisplayMode.all
for _ in 0..<DisplayMode.allCases.count { mode = mode.next }
check(mode == .all, "Mode cycle returns to All")
let reader = MetricsReader()
_ = reader.sample()
Thread.sleep(forTimeInterval: 1)
let s = reader.sample()
check(s.cpu != nil && (0...100).contains(s.cpu!), "Live CPU valid")
check(s.memoryValid && s.memoryUsed <= s.memoryTotal, "Live RAM valid")
check(s.diskValid && s.diskTotal > 0 && s.diskFree <= s.diskTotal, "Live storage valid")
if let gpu = s.gpu { check((0...100).contains(gpu), "Available GPU valid") } else { print("SKIP: GPU counters unavailable on this hardware") }
