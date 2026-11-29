#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
MODE="${1:-run}"
swift build -c release
BIN="$(swift build -c release --show-bin-path)/LittleMonitor"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
APP="$STAGE/Little Monitor.app"
# Package only the executable and public bundle metadata.
python3 - "$BIN" "$APP" <<'PYAPP'
from pathlib import Path
import plistlib, shutil, sys
binary, app = Path(sys.argv[1]), Path(sys.argv[2])
(app / "Contents/MacOS").mkdir(parents=True, exist_ok=True)
shutil.copyfile(binary, app / "Contents/MacOS/LittleMonitor")
(app / "Contents/MacOS/LittleMonitor").chmod(0o755)
metadata = {
    "CFBundleExecutable": "LittleMonitor",
    "CFBundleIdentifier": "io.axmn.littlemonitor",
    "CFBundleName": "Little Monitor",
    "CFBundlePackageType": "APPL",
    "CFBundleShortVersionString": "1.0.0",
    "CFBundleVersion": "1",
    "LSMinimumSystemVersion": "13.0",
    "LSUIElement": True,
    "NSPrincipalClass": "NSApplication",
}
(app / "Contents/Info.plist").write_bytes(plistlib.dumps(metadata))
PYAPP
/usr/bin/strip -S "$APP/Contents/MacOS/LittleMonitor"
/usr/bin/xattr -cr "$APP"
codesign --force --deep --sign - "$APP"
# Sign outside cloud-synced folders, which can attach Finder metadata.
python3 - "$APP" <<'PYCOPY'
from pathlib import Path
import shutil, sys
source = Path(sys.argv[1])
destination = Path("dist/Little Monitor.app")
if destination.exists(): shutil.rmtree(destination)
shutil.copytree(source, destination, copy_function=shutil.copy)
PYCOPY
APP="dist/Little Monitor.app"
case "$MODE" in
  --build) ;;
  --debug) lldb -- "$APP/Contents/MacOS/LittleMonitor" ;;
  --verify) open -n "$APP"; sleep 2; pgrep -x LittleMonitor ;;
  --logs|--telemetry) open -n "$APP"; /usr/bin/log stream --info --style compact --predicate 'process == "LittleMonitor"' ;;
  run) open -n "$APP" --args --show-panel ;;
  *) echo "Unknown option: $MODE" >&2; exit 2 ;;
esac
