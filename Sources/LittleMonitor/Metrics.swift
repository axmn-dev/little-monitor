import Foundation
import Darwin
import IOKit

struct Snapshot: Codable {
    var cpu: Double?
    var memoryUsed: UInt64 = 0
    var memoryTotal: UInt64 = ProcessInfo.processInfo.physicalMemory
    var compressed: UInt64 = 0
    var swap: UInt64 = 0
    var gpu: Double?
    var gpuMemory: UInt64?
    var diskTotal: UInt64 = 0
    var diskFree: UInt64 = 0
    var memoryValid = false
    var diskValid = false
    var memoryPercent: Double? { memoryValid ? Double(memoryUsed) / Double(memoryTotal) * 100 : nil }
    var diskPercent: Double? { diskValid && diskTotal > 0 ? (1 - Double(diskFree) / Double(diskTotal)) * 100 : nil }
}

enum DisplayMode: Int, CaseIterable, Identifiable {
    case all, cpu, ram, gpu, storage
    var id: Int { rawValue }
    var label: String { ["All four", "CPU", "RAM", "GPU", "Storage"][rawValue] }
    var next: Self { Self(rawValue: (rawValue + 1) % Self.allCases.count)! }
}

func cpuPercent(previous: [UInt32], current: [UInt32]) -> Double? {
    guard previous.count == 4, current.count == 4 else { return nil }
    let delta = zip(current, previous).map { Double($0 &- $1) }
    let total = delta.reduce(0, +)
    return total > 0 ? max(0, min(100, (total - delta[Int(CPU_STATE_IDLE)]) / total * 100)) : nil
}
func bytes(_ value: UInt64) -> String { ByteCountFormatter.string(fromByteCount: Int64(clamping: value), countStyle: .binary) }
func percent(_ value: Double?) -> String { value.map { String(format: "%.0f%%", $0) } ?? "—" }

final class MetricsReader {
    private var previous: [UInt32] = []
    func sample() -> Snapshot {
        var s = Snapshot()
        var cpu = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        let result = withUnsafeMutablePointer(to: &cpu) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count) }
        }
        if result == KERN_SUCCESS {
            let ticks = [cpu.cpu_ticks.0, cpu.cpu_ticks.1, cpu.cpu_ticks.2, cpu.cpu_ticks.3]
            s.cpu = cpuPercent(previous: previous, current: ticks)
            previous = ticks
        }
        var vm = vm_statistics64()
        count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let vmResult = withUnsafeMutablePointer(to: &vm) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics64(host, HOST_VM_INFO64, $0, &count) }
        }
        if vmResult == KERN_SUCCESS {
            let page = UInt64(vm_kernel_page_size)
            // App memory + wired + compressed; reclaimable file cache is excluded.
            let resident = UInt64(vm.active_count) + UInt64(vm.inactive_count) + UInt64(vm.wire_count)
            let reclaimable = UInt64(vm.purgeable_count) + UInt64(vm.external_page_count)
            s.memoryUsed = min(s.memoryTotal, (resident > reclaimable ? resident - reclaimable : 0) * page + UInt64(vm.compressor_page_count) * page)
            s.compressed = UInt64(vm.compressor_page_count) * page
            s.memoryValid = true
        }
        var swap = xsw_usage()
        var swapSize = MemoryLayout<xsw_usage>.size
        if sysctlbyname("vm.swapusage", &swap, &swapSize, nil, 0) == 0 { s.swap = swap.xsu_used }
        let disk = URL(fileURLWithPath: NSHomeDirectory())
        if let values = try? disk.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey]), let total = values.volumeTotalCapacity, let free = values.volumeAvailableCapacity, total > 0 {
            s.diskTotal = UInt64(total); s.diskFree = min(UInt64(free), s.diskTotal); s.diskValid = true
        }
        var iterator: io_iterator_t = 0
        if IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS {
            defer { IOObjectRelease(iterator) }
            while case let service = IOIteratorNext(iterator), service != 0 {
                defer { IOObjectRelease(service) }
                if let stats = IORegistryEntryCreateCFProperty(service, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? [String: Any] {
                    if let utilization = stats["Device Utilization %"] as? NSNumber {
                        s.gpu = max(s.gpu ?? 0, min(100, max(0, utilization.doubleValue)))
                    }
                    if let memory = stats["In use system memory"] as? NSNumber { s.gpuMemory = (s.gpuMemory ?? 0) + memory.uint64Value }
                }
            }
        }
        return s
    }
}
