// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "LittleMonitor", platforms: [.macOS(.v13)], products: [.executable(name: "LittleMonitor", targets: ["LittleMonitor"])], targets: [.executableTarget(name: "LittleMonitor"), .testTarget(name: "LittleMonitorTests", dependencies: ["LittleMonitor"])])
