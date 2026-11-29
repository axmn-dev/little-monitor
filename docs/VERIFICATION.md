# Release verification

## Scope

Initial Apple silicon release for macOS 13+. Intel and other macOS versions have not been verified.

## Checks

- Reviewed both Swift source files: local aggregate counters and one display preference; no network calls, credentials, personal file contents, or external runtime services.
- Standalone metric checks pass: interval CPU accounting, wraparound, unavailable values, display cycling, and live CPU/RAM/storage/GPU readings on Apple silicon.
- Native details and menu bar views rendered with live system readings for screenshots. Desktop content is excluded.
- Release executable builds with Swift command line tools. Application is locally ad-hoc signed; not Developer ID signed or notarized.
- XCTest requires full Xcode; the included GitHub workflow runs the suite on a macOS runner.
- Public source is deliberately selected; original session files, caches, logs, and previous local verification notes are excluded.
- Release archive contains the app bundle only. Personal paths and contact information are checked before publishing; checksums accompany the download.

## Limits

GPU counters are driver-dependent. RAM accounting and filesystem capacity may differ from Activity Monitor. A successful live reading is evidence on the tested machine, not a promise across all hardware.
