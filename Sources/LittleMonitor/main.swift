import AppKit
import SwiftUI
import Combine

@MainActor final class MonitorModel: ObservableObject {
    @Published var snapshot = Snapshot()
    @Published var history: [[Double]] = [[], [], [], []]
    @Published var mode: DisplayMode = DisplayMode(rawValue: UserDefaults.standard.integer(forKey: "displayMode")) ?? .all {
        didSet { UserDefaults.standard.set(mode.rawValue, forKey: "displayMode"); changed?() }
    }
    var changed: (() -> Void)?
    private let reader = MetricsReader()
    private var timer: Timer?
    func start() {
        update()
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.update() }
        }
    }
    func update() {
        snapshot = reader.sample()
        for (i, value) in [snapshot.cpu, snapshot.memoryPercent, snapshot.gpu, snapshot.diskPercent].enumerated() {
            if let value { history[i].append(value); history[i] = Array(history[i].suffix(30)) }
        }
        changed?()
    }
    var title: String {
        let s = snapshot
        let parts = ["C \(percent(s.cpu))", "R \(percent(s.memoryPercent))", "G \(percent(s.gpu))", "D \(percent(s.diskPercent))"]
        return mode == .all ? parts.joined(separator: "  ") : parts[mode.rawValue - 1]
    }
}

struct Sparkline: View {
    let values: [Double]
    let color: Color
    var body: some View {
        GeometryReader { g in
            Path { path in
                guard values.count > 1 else { return }
                for (i, value) in values.enumerated() {
                    let point = CGPoint(x: g.size.width * Double(i) / Double(values.count - 1), y: g.size.height * (1 - value / 100))
                    if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
            }.stroke(color, style: StrokeStyle(lineWidth: 1.5, lineJoin: .round))
        }.frame(height: 24).accessibilityHidden(true)
    }
}
struct MetricCard: View {
    let title: String
    let icon: String
    let value: String
    let detail: String
    let usage: Double?
    let color: Color
    let history: [Double]
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Image(systemName: icon).foregroundStyle(color).frame(width: 24, height: 24).background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 7))
                Text(title).font(.system(size: 12, weight: .medium))
                Spacer()
                Text(percent(usage)).font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary)
            }
            Text(value).font(.system(size: 16, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.75)
            Text(detail).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(2).frame(height: 28, alignment: .top)
            Sparkline(values: history, color: color)
            GeometryReader { g in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.09))
                    Capsule().fill(color).frame(width: g.size.width * max(0, min(100, usage ?? 0)) / 100)
                }
            }.frame(height: 4)
        }.padding(14).background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.primary.opacity(0.08)))
    }
}
struct Panel: View {
    @ObservedObject var model: MonitorModel
    var body: some View {
        let s = model.snapshot
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "desktopcomputer").font(.title2).foregroundStyle(.mint)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Little Monitor").font(.system(size: 18, weight: .semibold, design: .rounded))
                    Text("A little clarity for your Mac").font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                Circle().fill(.green).frame(width: 6, height: 6)
                Text("LIVE · 2s").font(.system(size: 10, weight: .medium, design: .monospaced)).foregroundStyle(.secondary)
            }
            HStack(spacing: 8) {
                Text("Menu bar").font(.system(size: 11)).foregroundStyle(.secondary)
                Spacer()
                ForEach(DisplayMode.allCases) { mode in
                    Button { model.mode = mode } label: {
                        Text(mode == .all ? "All" : mode.label).font(.system(size: 11, weight: .medium)).padding(.horizontal, 9).padding(.vertical, 6)
                            .background(model.mode == mode ? Color.accentColor.opacity(0.17) : Color.clear, in: Capsule())
                    }.buttonStyle(.plain).accessibilityLabel("Show \(mode.label) in menu bar")
                }
            }
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                GridRow {
                MetricCard(title: "CPU", icon: "cpu", value: percent(s.cpu), detail: "\(ProcessInfo.processInfo.activeProcessorCount) cores · system usage", usage: s.cpu, color: .green, history: model.history[0])
                MetricCard(title: "RAM", icon: "memorychip", value: s.memoryValid ? "\(bytes(s.memoryUsed)) / \(bytes(s.memoryTotal))" : "Unavailable", detail: s.memoryValid ? "\(bytes(s.memoryTotal - s.memoryUsed)) available" : "Memory reader unavailable", usage: s.memoryPercent, color: .orange, history: model.history[1])
                }
                GridRow {
                MetricCard(title: "GPU", icon: "display", value: percent(s.gpu), detail: s.gpuMemory.map { "\(bytes($0)) in use · shared RAM" } ?? "GPU counters unavailable", usage: s.gpu, color: .mint, history: model.history[2])
                MetricCard(title: "Storage", icon: "internaldrive", value: s.diskValid ? "\(bytes(s.diskTotal - s.diskFree)) / \(bytes(s.diskTotal))" : "Unavailable", detail: s.diskValid ? "\(bytes(s.diskFree)) free · startup disk" : "Storage reader unavailable", usage: s.diskPercent, color: .blue, history: model.history[3])
                }
            }
            HStack {
                Label("Compressed  \(bytes(s.compressed))", systemImage: "archivebox")
                Spacer()
                Text("Swap  \(bytes(s.swap))")
            }.font(.system(size: 11)).foregroundStyle(.secondary)
            Text("Graphs show the last minute. RAM excludes reclaimable file cache. GPU uses shared memory; its counters depend on macOS support.")
                .font(.system(size: 10)).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
            Divider()
            HStack {
                Text("Click monitor icon to cycle · click numbers for details").font(.system(size: 10)).foregroundStyle(.secondary)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }.buttonStyle(.plain).font(.system(size: 11))
            }
        }.padding(20).frame(width: 450)
    }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = MonitorModel()
    let popover = NSPopover()
    var item: NSStatusItem!
    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "desktopcomputer", accessibilityDescription: "Cycle monitor display")
            button.imagePosition = .imageLeading
            button.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
            button.target = self; button.action = #selector(clicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = "Click monitor icon to cycle All → CPU → RAM → GPU → Storage. Click numbers for details. Right-click also cycles."
        }
        popover.behavior = .transient
        model.changed = { [weak self] in self?.item.button?.title = "  " + (self?.model.title ?? "") }
        model.start()
        if CommandLine.arguments.contains("--show-panel") { showPanel() }
    }
    @objc func clicked() {
        guard let button = item.button, let event = NSApp.currentEvent else { return }
        let point = button.convert(event.locationInWindow, from: nil)
        if event.type == .rightMouseUp || point.x < 26 { model.mode = model.mode.next }
        else if popover.isShown { popover.performClose(nil) }
        else { showPanel() }
    }
    func showPanel() {
        guard let button = item.button else { return }
        // Give AppKit an explicit, screen-bounded viewport. SwiftUI's grid
        // must not determine the popover's initial height from a partial layout.
        let screen = button.window?.screen ?? NSScreen.main
        let height = min(CGFloat(620), max(CGFloat(200), (screen?.visibleFrame.height ?? 800) - 40))
        let root = ScrollView(.vertical) {
            Panel(model: model).fixedSize(horizontal: false, vertical: true)
        }.frame(width: 450, height: height, alignment: .top)
        let controller = NSHostingController(rootView: root)
        controller.preferredContentSize = NSSize(width: 450, height: height)
        popover.contentViewController = controller
        popover.contentSize = NSSize(width: 450, height: height)
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }
}

if CommandLine.arguments.contains("--diagnostics") {
    let reader = MetricsReader()
    _ = reader.sample()
    Thread.sleep(forTimeInterval: 1)
    let snapshot = reader.sample()
    let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    if let data = try? encoder.encode(snapshot), let json = String(data: data, encoding: .utf8) { print(json) }
    exit(snapshot.cpu != nil && snapshot.memoryValid && snapshot.diskValid ? 0 : 1)
}
MainActor.assumeIsolated {
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()

}
