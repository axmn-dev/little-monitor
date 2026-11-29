# Little Monitor architecture

```mermaid
flowchart LR
    User -->|icon click: cycle| Menu[AppKit menu bar item]
    User -->|number click: details| Panel[SwiftUI transient popover]
    Menu <--> Model[Observable model + display preferences]
    Panel <--> Model
    Timer[2-second timer] --> Reader[MetricsReader]
    Reader -->|read only| Mach[Mach CPU and VM counters]
    Reader -->|read only| IO[IOKit GPU statistics]
    Reader -->|read only| FS[Startup volume capacity]
    Reader -->|read only| Sysctl[Swap counters]
    Reader --> Model
    Model --> History[30 samples per metric in process memory]
    Model --> Defaults[App-scoped UserDefaults]
```

Trust boundary: a local user app reads OS counters. No network, shell subprocesses, database, privileged helper, stored telemetry, or AXMN runtime dependency. Only display preferences persist. Driver-dependent GPU absence is represented explicitly.

| Feature | State |
|---|---|
| CPU, RAM, GPU, storage sampling | Built |
| All and individual display modes | Built |
| Dropdown, graphs, compressed memory, swap | Built |
| Preferences across launches | Built |
| Automatic launch at login | Not implemented; macOS Login Items can manage it |
| Developer ID signing / notarization | Not configured; local ad-hoc signing |
