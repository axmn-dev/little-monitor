#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
CHECK_DIR="$(mktemp -d)"
trap 'rm -rf "$CHECK_DIR"' EXIT
swiftc Sources/LittleMonitor/Metrics.swift Verification/main.swift -o "$CHECK_DIR/check"
"$CHECK_DIR/check"
