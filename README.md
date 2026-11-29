# Little Monitor

A small, free macOS menu bar app for CPU, RAM, GPU, and storage usage.
Built with SwiftUI and AppKit. No account, subscription, ads, or third-party dependencies.

![Little Monitor details panel](docs/screenshots/details.png)

## Download and install

**[Download Little Monitor for Apple silicon](https://github.com/axmn-dev/little-monitor/releases/latest/download/Little-Monitor-macOS-arm64.zip)** · [All releases](https://github.com/axmn-dev/little-monitor/releases)

Requires **macOS 13 or later** on an **Apple silicon Mac** (M-series).
Intel builds are not provided or tested.

1. Download and unzip the release.
2. Drag **Little Monitor.app** into **Applications** and open it.
3. Find the monitor icon and readings in the menu bar. There is no Dock icon.

The download is locally ad-hoc signed, **not Apple Developer ID signed or notarized**.
macOS may block the first launch. If you trust this release, attempt to open it,
then use **System Settings → Privacy & Security → Open Anyway** and confirm.
Alternatively, build from source below. Do not disable Gatekeeper globally.

## Use

![Live menu bar readings](docs/screenshots/menu-bar.png)

- **Click the numbers** to show or hide the details panel.
- **Click the monitor icon**, or right-click the menu bar item, to cycle **All → CPU → RAM → GPU → Storage**.
- Choose a display directly using the buttons at the top of the panel.
- Display preferences persist across launches. Quit using the panel's **Quit** button.
- For automatic startup, add the app in **System Settings → General → Login Items → Open at Login**. The app does not enable this automatically.

**C** = CPU, **R** = RAM, **G** = GPU, **D** = storage.
Readings update every two seconds; graphs accumulate approximately one minute of history.
A dash means unavailable, not zero. Screenshots show the app's native views with live readings;
the surrounding desktop is excluded.

## What the readings mean

- **CPU:** interval-based usage across all cores, normalized to 0–100%. The first sample needs a second reading.
- **RAM:** estimates app + wired + compressed memory, excluding reclaimable file cache. Sampling and accounting can differ from Activity Monitor.
- **GPU:** available IOAccelerator utilization and memory counters. These depend on hardware and macOS and may be unavailable. On Apple silicon, GPU memory is shared RAM, not an additional memory pool.
- **Storage:** total minus filesystem-reported free space on the home volume, including APFS allocation effects. Purgeable space is not counted as free.
- The panel also shows compressed memory and swap usage.

## Privacy

The app reads local aggregate system counters. It has no networking, analytics,
accounts, advertising, or background server. It does not inspect your documents,
browser activity, camera, microphone, or individual process names. It stores only
the selected display mode in macOS preferences. Graph history stays in memory.

## Build from source

Install Apple's Swift command line tools (Swift 5.9+) on macOS, then:

```sh
git clone https://github.com/axmn-dev/little-monitor.git
cd little-monitor
bash script/check_metrics.sh
bash script/build_and_run.sh --build
open "dist/Little Monitor.app"
```

The build script produces a release executable and an ad-hoc signed app bundle.
Running it without `--build` also opens the details panel.

```sh
# Run diagnostics locally; reports system resource numbers.
"dist/Little Monitor.app/Contents/MacOS/LittleMonitor" --diagnostics
# Additional XCTest suite, requiring a full Xcode installation:
swift test
```

GPU counters are optional; unsupported hardware should show unavailable readings.
See [architecture](DIAGRAMS.md) and [release verification](docs/VERIFICATION.md).

## Feedback and contributions

[Open an issue](https://github.com/axmn-dev/little-monitor/issues) with your macOS version,
Mac chip, expected behavior, and what happened. Remove personal details from logs or screenshots.
Small fixes and improvements are welcome.

## License

[MIT](LICENSE) — free to use, modify, and redistribute. Provided without warranty.
